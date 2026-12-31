import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/features/payment_execution/application/checkout_staging_calculator.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:uuid/uuid.dart';

typedef IdGenerator = String Function();

class CheckoutStagingBloc extends Bloc<CheckoutStagingEvent, CheckoutStagingState> {
  CheckoutStagingBloc({
    required ConnectivityPort connectivityPort,
    required WalRepositoryPort walRepository,
    required DualClock clock,
    required StoreMoneySettings settings,
    IdGenerator? idGenerator,
    Future<String> Function()? claimOrderId,
  }) : _connectivityPort = connectivityPort,
       _walRepository = walRepository,
       _clock = clock,
       _idGenerator = idGenerator ?? const Uuid().v7,
       _claimOrderId = claimOrderId,
       _calculator = CheckoutStagingCalculator(settings),
       super(
         CheckoutStagingState(
           cartSnapshot: CheckoutCartSnapshot(pricing: OrderPricingBreakdown.empty(settings)),
         ),
       ) {
    on<CheckoutStagingStarted>(_onStarted);
    on<CheckoutStagingTenderLegAdded>(_onTenderLegAdded);
    on<CheckoutStagingTenderLegAmountChanged>(_onTenderLegAmountChanged);
    on<CheckoutStagingTenderLegRemoved>(_onTenderLegRemoved);
    on<CheckoutStagingSplitEvenlyRequested>(_onSplitEvenlyRequested);
    on<CheckoutStagingEdcConnectionStatusChanged>(_onEdcConnectionStatusChanged);
    on<CheckoutStagingConnectivityStatusChanged>(_onConnectivityStatusChanged);
    on<CheckoutStagingConfirmAndLockOrderRequested>(_onConfirmAndLockOrderRequested);
  }

  final ConnectivityPort _connectivityPort;
  final WalRepositoryPort _walRepository;
  final DualClock _clock;
  final IdGenerator _idGenerator;
  final Future<String> Function()? _claimOrderId;
  final CheckoutStagingCalculator _calculator;
  StreamSubscription<ConnectivityState>? _connectivitySubscription;
  int? _lastLockAttemptMonotonicMs;

  bool get _isFrozen => state.isLocking || state.lockedOrderId != null;

  Future<void> _onStarted(CheckoutStagingStarted event, Emitter<CheckoutStagingState> emit) async {
    await _connectivitySubscription?.cancel();
    _lastLockAttemptMonotonicMs = null;

    final isOnline = await _connectivityPort.currentStatus() == ConnectivityState.online;
    final cap = await _loadOfflineCapSnapshot();
    if (isClosed) return;
    final preRounding = event.cartSnapshot.pricing.preRoundingTotalMinor;
    emit(
      CheckoutStagingState(
        cartSnapshot: event.cartSnapshot,
        shiftId: event.shiftId,
        operatorId: event.operatorId,
        receiptNumber: event.receiptNumber ?? 'rcp-${_clock.serverSyncedMs}',
        orderNote: event.orderNote,
        preRoundingTotalMinor: preRounding.minor,
        orderTotalMinor: preRounding.minor,
        isOnline: isOnline,
        isEdcConnected: event.isEdcConnected,
        offlineQueuedCount: cap.queuedCount,
        offlineCumulativeExposureMinor: cap.cumulativeExposureMinor.minor,
        railAvailability: _rails(
          isOnline: isOnline,
          isEdcConnected: event.isEdcConnected,
          legs: const <StagedTenderLeg>[],
          queuedCount: cap.queuedCount,
          cumulativeExposureMinor: cap.cumulativeExposureMinor.minor,
        ),
      ),
    );
    _connectivitySubscription = _connectivityPort.statusStream.listen((next) {
      if (!isClosed) {
        add(CheckoutStagingConnectivityStatusChanged(isOnline: next == ConnectivityState.online));
      }
    });
  }

  void _onTenderLegAdded(CheckoutStagingTenderLegAdded event, Emitter<CheckoutStagingState> emit) {
    if (_isFrozen) return;
    final resolvedAmount = _calculator.resolveLegAmount(
      state: state,
      tenderType: event.tenderType,
      requestedMinor: event.amountMinor,
    );
    if (resolvedAmount == null) return;
    final updatedLegs = <StagedTenderLeg>[
      ...state.legs,
      StagedTenderLeg(
        id: _idGenerator(),
        tenderType: event.tenderType,
        amountMinor: resolvedAmount,
      ),
    ];
    final roundingDelta = _calculator.computeCashRoundingDelta(
      preRoundingTotalMinor: state.preRoundingTotalMinor,
      legs: updatedLegs,
    );
    _emitLegs(emit, updatedLegs, roundingDelta: roundingDelta);
  }

  void _onTenderLegAmountChanged(
    CheckoutStagingTenderLegAmountChanged event,
    Emitter<CheckoutStagingState> emit,
  ) {
    if (_isFrozen) return;
    if (event.amountMinor < 0) {
      emit(state.copyWith(errorMessage: 'Leg amount cannot be negative.'));
      return;
    }
    final index = state.legs.indexWhere((leg) => leg.id == event.legId);
    if (index < 0) return;
    if (event.amountMinor > state.remainingToAllocateMinor + state.legs[index].amountMinor) return;
    final updatedLegs = List<StagedTenderLeg>.of(state.legs);
    updatedLegs[index] = updatedLegs[index].copyWith(amountMinor: event.amountMinor);
    _emitLegs(emit, updatedLegs, roundingDelta: state.cashRoundingMinor);
  }

  void _onTenderLegRemoved(
    CheckoutStagingTenderLegRemoved event,
    Emitter<CheckoutStagingState> emit,
  ) {
    if (_isFrozen) return;
    final keptLegs = state.legs.where((leg) => leg.id != event.legId).toList(growable: false);
    final roundingDelta = _calculator.computeCashRoundingDelta(
      preRoundingTotalMinor: state.preRoundingTotalMinor,
      legs: keptLegs,
    );
    final updatedLegs = _calculator.trimToTotal(
      legs: keptLegs,
      total: state.preRoundingTotalMinor + roundingDelta,
    );
    _emitLegs(emit, updatedLegs, roundingDelta: roundingDelta);
  }

  void _onSplitEvenlyRequested(
    CheckoutStagingSplitEvenlyRequested event,
    Emitter<CheckoutStagingState> emit,
  ) {
    if (_isFrozen || state.legs.isEmpty) return;
    final updatedLegs = _calculator.splitEvenly(legs: state.legs, total: state.orderTotalMinor);
    _emitLegs(emit, updatedLegs, roundingDelta: state.cashRoundingMinor);
  }

  void _emitLegs(
    Emitter<CheckoutStagingState> emit,
    List<StagedTenderLeg> legs, {
    required int roundingDelta,
  }) => emit(
    state.copyWith(
      legs: List<StagedTenderLeg>.unmodifiable(legs),
      cashRoundingMinor: roundingDelta,
      orderTotalMinor: state.preRoundingTotalMinor + roundingDelta,
      railAvailability: _rails(legs: legs),
      clearErrorMessage: true,
    ),
  );

  void _onEdcConnectionStatusChanged(
    CheckoutStagingEdcConnectionStatusChanged event,
    Emitter<CheckoutStagingState> emit,
  ) {
    emit(
      state.copyWith(
        isEdcConnected: event.isConnected,
        railAvailability: _rails(isEdcConnected: event.isConnected),
      ),
    );
  }

  Future<void> _onConnectivityStatusChanged(
    CheckoutStagingConnectivityStatusChanged event,
    Emitter<CheckoutStagingState> emit,
  ) async {
    final cap = await _loadOfflineCapSnapshot();
    if (isClosed) return;
    emit(
      state.copyWith(
        isOnline: event.isOnline,
        offlineQueuedCount: cap.queuedCount,
        offlineCumulativeExposureMinor: cap.cumulativeExposureMinor.minor,
        railAvailability: _rails(
          isOnline: event.isOnline,
          queuedCount: cap.queuedCount,
          cumulativeExposureMinor: cap.cumulativeExposureMinor.minor,
        ),
      ),
    );
  }

  Future<void> _onConfirmAndLockOrderRequested(
    CheckoutStagingConfirmAndLockOrderRequested event,
    Emitter<CheckoutStagingState> emit,
  ) async {
    final nowMonotonic = _clock.monotonicMs;
    final lastAttempt = _lastLockAttemptMonotonicMs;
    if (_isFrozen) return;
    if (lastAttempt != null && nowMonotonic - lastAttempt < PosInvariants.singleFlightDebounceMs) {
      return;
    }
    _lastLockAttemptMonotonicMs = nowMonotonic;

    final cap = await _loadOfflineCapSnapshot();
    if (isClosed) return;
    final rails = _rails(
      queuedCount: cap.queuedCount,
      cumulativeExposureMinor: cap.cumulativeExposureMinor.minor,
    );
    final validationError = _calculator.validateForLock(state: state, rails: rails);
    if (validationError != null) {
      emit(
        state.copyWith(
          offlineQueuedCount: cap.queuedCount,
          offlineCumulativeExposureMinor: cap.cumulativeExposureMinor.minor,
          railAvailability: rails,
          errorMessage: validationError,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isLocking: true,
        offlineQueuedCount: cap.queuedCount,
        offlineCumulativeExposureMinor: cap.cumulativeExposureMinor.minor,
        railAvailability: rails,
        clearErrorMessage: true,
      ),
    );

    final nowServerMs = _clock.serverSyncedMs;
    final String orderId;
    final List<PaymentLeg> paymentLegs;

    try {
      final claimedId = await _claimOrderId?.call();
      orderId = claimedId ?? _idGenerator();
      paymentLegs = _calculator.buildPaymentLegs(
        state: state,
        orderId: orderId,
        nowServerMs: nowServerMs,
        nextId: _idGenerator,
      );
      await _walRepository.commitOrderAndLegs(
        order: _calculator.buildLockedOrder(
          state: state,
          orderId: orderId,
          receiptNumber: claimedId == null ? state.receiptNumber : '#$claimedId',
          nowServerMs: nowServerMs,
        ),
        lineItems: _calculator.buildOrderLineItems(
          state: state,
          orderId: orderId,
          nextId: _idGenerator,
        ),
        legs: paymentLegs,
      );
    } on Object catch (error) {
      if (isClosed) return;
      emit(state.copyWith(isLocking: false, errorMessage: 'Failed to lock order: $error'));
      return;
    }

    if (isClosed) return;
    emit(
      state.copyWith(
        isLocking: false,
        lockedOrderId: orderId,
        lockedLegs: List<PaymentLeg>.unmodifiable(paymentLegs),
        targetRoute: _calculator.resolveTargetRoute(state.legs),
        clearErrorMessage: true,
      ),
    );
  }

  Map<TenderType, TenderRailAvailability> _rails({
    bool? isOnline,
    bool? isEdcConnected,
    List<StagedTenderLeg>? legs,
    int? queuedCount,
    int? cumulativeExposureMinor,
  }) => _calculator.evaluateRailAvailability(
    isOnline: isOnline ?? state.isOnline,
    isEdcConnected: isEdcConnected ?? state.isEdcConnected,
    legs: legs ?? state.legs,
    offlineQueuedCount: queuedCount ?? state.offlineQueuedCount,
    offlineCumulativeExposureMinor: cumulativeExposureMinor ?? state.offlineCumulativeExposureMinor,
  );

  Future<OfflineCapSnapshot> _loadOfflineCapSnapshot() => _walRepository.getOfflineCapSnapshot(
    maskedCardHash: null,
    nowMonotonicMs: _clock.monotonicMs,
  );

  @override
  Future<void> close() async {
    await _connectivitySubscription?.cancel();
    return super.close();
  }
}
