import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';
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
  }) : _connectivityPort = connectivityPort,
       _walRepository = walRepository,
       _clock = clock,
       _idGenerator = idGenerator ?? const Uuid().v7,
       _calculator = CheckoutStagingCalculator(settings),
       super(
         CheckoutStagingState(
           cartSnapshot: CheckoutCartSnapshot(pricing: OrderPricingBreakdown.empty(settings)),
         ),
       ) {
    on<CheckoutStagingStarted>(_onStarted);
    on<TenderLegAdded>(_onTenderLegAdded);
    on<TenderLegAmountChanged>(_onTenderLegAmountChanged);
    on<TenderLegRemoved>(_onTenderLegRemoved);
    on<SplitEvenlyRequested>(_onSplitEvenlyRequested);
    on<EdcConnectionStatusChanged>(_onEdcConnectionStatusChanged);
    on<ConnectivityStatusChanged>(_onConnectivityStatusChanged);
    on<ConfirmAndLockOrderRequested>(_onConfirmAndLockOrderRequested);
  }

  final ConnectivityPort _connectivityPort;
  final WalRepositoryPort _walRepository;
  final DualClock _clock;
  final IdGenerator _idGenerator;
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
        add(ConnectivityStatusChanged(isOnline: next == ConnectivityState.online));
      }
    });
  }

  void _onTenderLegAdded(TenderLegAdded event, Emitter<CheckoutStagingState> emit) {
    if (_isFrozen) return;
    final legId = _idGenerator();
    final tentative = <StagedTenderLeg>[
      ...state.legs,
      StagedTenderLeg(id: legId, tenderType: event.tenderType, amountMinor: 0),
    ];
    final roundingDelta = _calculator.computeCashRoundingDelta(
      preRoundingTotalMinor: state.preRoundingTotalMinor,
      legs: tentative,
    );
    final updatedTotal = state.preRoundingTotalMinor + roundingDelta;
    final remaining = updatedTotal - state.allocatedTotalMinor;
    final requestedAmount = event.amountMinor;
    final resolvedAmount = requestedAmount != null && requestedAmount > 0
        ? requestedAmount
        : (remaining > 0 ? remaining : 0);
    final updatedLegs = <StagedTenderLeg>[
      ...state.legs,
      StagedTenderLeg(id: legId, tenderType: event.tenderType, amountMinor: resolvedAmount),
    ];
    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        cashRoundingMinor: roundingDelta,
        orderTotalMinor: updatedTotal,
        railAvailability: _rails(legs: updatedLegs),
        clearErrorMessage: true,
      ),
    );
  }

  void _onTenderLegAmountChanged(TenderLegAmountChanged event, Emitter<CheckoutStagingState> emit) {
    if (_isFrozen) return;
    if (event.amountMinor < 0) {
      emit(state.copyWith(errorMessage: 'Leg amount cannot be negative.'));
      return;
    }
    final index = state.legs.indexWhere((leg) => leg.id == event.legId);
    if (index < 0) return;
    final updatedLegs = List<StagedTenderLeg>.of(state.legs);
    updatedLegs[index] = updatedLegs[index].copyWith(amountMinor: event.amountMinor);
    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        railAvailability: _rails(legs: updatedLegs),
        clearErrorMessage: true,
      ),
    );
  }

  void _onTenderLegRemoved(TenderLegRemoved event, Emitter<CheckoutStagingState> emit) {
    if (_isFrozen) return;
    final updatedLegs = state.legs.where((leg) => leg.id != event.legId).toList(growable: false);
    final roundingDelta = _calculator.computeCashRoundingDelta(
      preRoundingTotalMinor: state.preRoundingTotalMinor,
      legs: updatedLegs,
    );
    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        cashRoundingMinor: roundingDelta,
        orderTotalMinor: state.preRoundingTotalMinor + roundingDelta,
        railAvailability: _rails(legs: updatedLegs),
        clearErrorMessage: true,
      ),
    );
  }

  void _onSplitEvenlyRequested(SplitEvenlyRequested event, Emitter<CheckoutStagingState> emit) {
    if (_isFrozen || state.legs.isEmpty) return;
    final shares = MoneyRounding.allocateEqually(
      Money(state.orderTotalMinor, _calculator.settings.currency),
      state.legs.length,
    );
    final updatedLegs = <StagedTenderLeg>[
      for (var i = 0; i < state.legs.length; i++)
        state.legs[i].copyWith(amountMinor: shares[i].minor),
    ];
    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        railAvailability: _rails(legs: updatedLegs),
        clearErrorMessage: true,
      ),
    );
  }

  void _onEdcConnectionStatusChanged(
    EdcConnectionStatusChanged event,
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
    ConnectivityStatusChanged event,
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
    ConfirmAndLockOrderRequested event,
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
    final orderId = _idGenerator();
    final paymentLegs = _calculator.buildPaymentLegs(
      state: state,
      orderId: orderId,
      nowServerMs: nowServerMs,
      nextId: _idGenerator,
    );

    try {
      await _walRepository.commitOrderAndLegs(
        order: _calculator.buildLockedOrder(
          state: state,
          orderId: orderId,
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
