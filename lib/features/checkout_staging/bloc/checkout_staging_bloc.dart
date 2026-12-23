import 'dart:async';

import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/idr_rounding.dart';
import 'package:aegistill_mpos/domain/financial/pos_invariants.dart';
import 'package:aegistill_mpos/features/checkout_staging/bloc/checkout_staging_event.dart';
import 'package:aegistill_mpos/features/checkout_staging/bloc/checkout_staging_state.dart';
import 'package:aegistill_mpos/ports/connectivity_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

typedef IdGenerator = String Function();

class CheckoutStagingBloc extends Bloc<CheckoutStagingEvent, CheckoutStagingState> {
  CheckoutStagingBloc({
    required ConnectivityPort connectivityPort,
    required WalRepositoryPort walRepository,
    required DualClock clock,
    IdGenerator? idGenerator,
  }) : _connectivityPort = connectivityPort,
       _walRepository = walRepository,
       _clock = clock,
       _idGenerator = idGenerator ?? const Uuid().v7,
       super(const CheckoutStagingState()) {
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

  StreamSubscription<ConnectivityState>? _connectivitySubscription;
  int? _lastLockAttemptMonotonicMs;

  static const String _offlineReason = 'Requires internet connection';
  static const String _edcDisconnectedReason = 'EDC terminal disconnected';

  Future<void> _onStarted(CheckoutStagingStarted event, Emitter<CheckoutStagingState> emit) async {
    await _connectivitySubscription?.cancel();
    _lastLockAttemptMonotonicMs = null;

    final status = await _connectivityPort.currentStatus();
    final isOnline = status == ConnectivityState.online;
    final capSnapshot = await _loadOfflineCapSnapshot();
    final preRounding = event.cartSnapshot.pricing.preRoundingTotalMinor;
    final receipt = event.receiptNumber ?? 'RCP-${_clock.serverSyncedMs}';
    final rails = _evaluateRailAvailability(
      isOnline: isOnline,
      isEdcConnected: event.isEdcConnected,
      legs: const <StagedTenderLeg>[],
      offlineQueuedCount: capSnapshot.queuedCount,
      offlineCumulativeExposureMinor: capSnapshot.cumulativeExposureMinor,
    );

    emit(
      CheckoutStagingState(
        cartSnapshot: event.cartSnapshot,
        shiftId: event.shiftId,
        operatorId: event.operatorId,
        receiptNumber: receipt,
        orderNote: event.orderNote,
        preRoundingTotalMinor: preRounding,
        orderTotalMinor: preRounding,
        isOnline: isOnline,
        isEdcConnected: event.isEdcConnected,
        offlineQueuedCount: capSnapshot.queuedCount,
        offlineCumulativeExposureMinor: capSnapshot.cumulativeExposureMinor,
        railAvailability: rails,
      ),
    );

    _connectivitySubscription = _connectivityPort.statusStream.listen((next) {
      if (!isClosed) {
        add(ConnectivityStatusChanged(isOnline: next == ConnectivityState.online));
      }
    });
  }

  void _onTenderLegAdded(TenderLegAdded event, Emitter<CheckoutStagingState> emit) {
    if (state.isLocking || state.lockedOrderId != null) {
      return;
    }

    final currentAllocated = state.allocatedTotalMinor;
    final tentativeLegs = <StagedTenderLeg>[
      ...state.legs,
      StagedTenderLeg(id: _idGenerator(), tenderType: event.tenderType, amountMinor: 0),
    ];

    final roundingDelta = _computeCashRoundingDelta(
      preRoundingTotalMinor: state.preRoundingTotalMinor,
      legs: tentativeLegs,
    );
    final updatedOrderTotal = state.preRoundingTotalMinor + roundingDelta;
    final remaining = updatedOrderTotal - currentAllocated;
    final autoAmount = remaining > 0 ? remaining : 0;

    final updatedLegs = List<StagedTenderLeg>.of(state.legs)
      ..add(
        StagedTenderLeg(
          id: tentativeLegs.last.id,
          tenderType: event.tenderType,
          amountMinor: autoAmount,
        ),
      );

    final rails = _evaluateRailAvailability(
      isOnline: state.isOnline,
      isEdcConnected: state.isEdcConnected,
      legs: updatedLegs,
      offlineQueuedCount: state.offlineQueuedCount,
      offlineCumulativeExposureMinor: state.offlineCumulativeExposureMinor,
    );

    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        cashRoundingMinor: roundingDelta,
        orderTotalMinor: updatedOrderTotal,
        railAvailability: rails,
        clearErrorMessage: true,
      ),
    );
  }

  void _onTenderLegAmountChanged(TenderLegAmountChanged event, Emitter<CheckoutStagingState> emit) {
    if (state.isLocking || state.lockedOrderId != null) {
      return;
    }
    if (event.amountMinor < 0) {
      emit(state.copyWith(errorMessage: 'Leg amount cannot be negative.'));
      return;
    }

    final index = state.legs.indexWhere((leg) => leg.id == event.legId);
    if (index < 0) {
      return;
    }

    final updatedLegs = List<StagedTenderLeg>.of(state.legs);
    updatedLegs[index] = updatedLegs[index].copyWith(amountMinor: event.amountMinor);

    final rails = _evaluateRailAvailability(
      isOnline: state.isOnline,
      isEdcConnected: state.isEdcConnected,
      legs: updatedLegs,
      offlineQueuedCount: state.offlineQueuedCount,
      offlineCumulativeExposureMinor: state.offlineCumulativeExposureMinor,
    );

    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        railAvailability: rails,
        clearErrorMessage: true,
      ),
    );
  }

  void _onTenderLegRemoved(TenderLegRemoved event, Emitter<CheckoutStagingState> emit) {
    if (state.isLocking || state.lockedOrderId != null) {
      return;
    }

    final updatedLegs = state.legs.where((leg) => leg.id != event.legId).toList(growable: false);

    final roundingDelta = _computeCashRoundingDelta(
      preRoundingTotalMinor: state.preRoundingTotalMinor,
      legs: updatedLegs,
    );
    final updatedOrderTotal = state.preRoundingTotalMinor + roundingDelta;

    final rails = _evaluateRailAvailability(
      isOnline: state.isOnline,
      isEdcConnected: state.isEdcConnected,
      legs: updatedLegs,
      offlineQueuedCount: state.offlineQueuedCount,
      offlineCumulativeExposureMinor: state.offlineCumulativeExposureMinor,
    );

    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        cashRoundingMinor: roundingDelta,
        orderTotalMinor: updatedOrderTotal,
        railAvailability: rails,
        clearErrorMessage: true,
      ),
    );
  }

  void _onSplitEvenlyRequested(SplitEvenlyRequested event, Emitter<CheckoutStagingState> emit) {
    if (state.isLocking || state.lockedOrderId != null || state.legs.isEmpty) {
      return;
    }

    final shares = IdrRounding.allocateEqually(state.orderTotalMinor, state.legs.length);
    final updatedLegs = <StagedTenderLeg>[
      for (var i = 0; i < state.legs.length; i++) state.legs[i].copyWith(amountMinor: shares[i]),
    ];

    final rails = _evaluateRailAvailability(
      isOnline: state.isOnline,
      isEdcConnected: state.isEdcConnected,
      legs: updatedLegs,
      offlineQueuedCount: state.offlineQueuedCount,
      offlineCumulativeExposureMinor: state.offlineCumulativeExposureMinor,
    );

    emit(
      state.copyWith(
        legs: List<StagedTenderLeg>.unmodifiable(updatedLegs),
        railAvailability: rails,
        clearErrorMessage: true,
      ),
    );
  }

  void _onEdcConnectionStatusChanged(
    EdcConnectionStatusChanged event,
    Emitter<CheckoutStagingState> emit,
  ) {
    final rails = _evaluateRailAvailability(
      isOnline: state.isOnline,
      isEdcConnected: event.isConnected,
      legs: state.legs,
      offlineQueuedCount: state.offlineQueuedCount,
      offlineCumulativeExposureMinor: state.offlineCumulativeExposureMinor,
    );

    emit(state.copyWith(isEdcConnected: event.isConnected, railAvailability: rails));
  }

  Future<void> _onConnectivityStatusChanged(
    ConnectivityStatusChanged event,
    Emitter<CheckoutStagingState> emit,
  ) async {
    final capSnapshot = await _loadOfflineCapSnapshot();
    final rails = _evaluateRailAvailability(
      isOnline: event.isOnline,
      isEdcConnected: state.isEdcConnected,
      legs: state.legs,
      offlineQueuedCount: capSnapshot.queuedCount,
      offlineCumulativeExposureMinor: capSnapshot.cumulativeExposureMinor,
    );

    emit(
      state.copyWith(
        isOnline: event.isOnline,
        offlineQueuedCount: capSnapshot.queuedCount,
        offlineCumulativeExposureMinor: capSnapshot.cumulativeExposureMinor,
        railAvailability: rails,
      ),
    );
  }

  Future<void> _onConfirmAndLockOrderRequested(
    ConfirmAndLockOrderRequested event,
    Emitter<CheckoutStagingState> emit,
  ) async {
    final nowMonotonic = _clock.monotonicMs;
    final lastAttempt = _lastLockAttemptMonotonicMs;
    if (state.isLocking || state.lockedOrderId != null) {
      return;
    }
    if (lastAttempt != null && nowMonotonic - lastAttempt < PosInvariants.singleFlightDebounceMs) {
      return;
    }

    _lastLockAttemptMonotonicMs = nowMonotonic;

    if (state.legs.isEmpty) {
      emit(state.copyWith(errorMessage: 'Add at least one tender leg.'));
      return;
    }
    if (state.legs.any((leg) => leg.amountMinor <= 0)) {
      emit(state.copyWith(errorMessage: 'All tender leg amounts must be greater than zero.'));
      return;
    }
    if (state.remainingToAllocateMinor != 0) {
      emit(state.copyWith(errorMessage: 'Allocated tender total must match order total.'));
      return;
    }

    final capSnapshot = await _loadOfflineCapSnapshot();
    final rails = _evaluateRailAvailability(
      isOnline: state.isOnline,
      isEdcConnected: state.isEdcConnected,
      legs: state.legs,
      offlineQueuedCount: capSnapshot.queuedCount,
      offlineCumulativeExposureMinor: capSnapshot.cumulativeExposureMinor,
    );

    for (final leg in state.legs) {
      final availability = rails[leg.tenderType];
      if (availability != null && !availability.isAvailable) {
        emit(
          state.copyWith(
            offlineQueuedCount: capSnapshot.queuedCount,
            offlineCumulativeExposureMinor: capSnapshot.cumulativeExposureMinor,
            railAvailability: rails,
            errorMessage: availability.unavailableReason,
          ),
        );
        return;
      }
    }

    emit(
      state.copyWith(
        isLocking: true,
        offlineQueuedCount: capSnapshot.queuedCount,
        offlineCumulativeExposureMinor: capSnapshot.cumulativeExposureMinor,
        railAvailability: rails,
        clearErrorMessage: true,
      ),
    );

    final nowServerMs = _clock.serverSyncedMs;
    final orderId = _idGenerator();
    final cart = state.cartSnapshot;
    final order = Order(
      id: orderId,
      receiptNumber: state.receiptNumber,
      shiftId: state.shiftId,
      operatorId: state.operatorId,
      note: state.orderNote,
      subtotalMinor: cart.pricing.subtotalMinor,
      discountMode: cart.discountMode,
      discountMinor: cart.pricing.discountMinor,
      netTaxableMinor: cart.pricing.netTaxableMinor,
      taxMinor: cart.pricing.taxMinor,
      cashRoundingMinor: state.cashRoundingMinor,
      mdrMinor: cart.pricing.mdrMinor,
      totalMinor: state.orderTotalMinor,
      refundableRemainingMinor: state.orderTotalMinor,
      status: OrderStatus.locked,
      version: 1,
      createdAtServerMs: nowServerMs,
      updatedAtServerMs: nowServerMs,
    );

    final lineItems = <OrderLineItem>[
      for (final item in cart.items)
        OrderLineItem(
          id: _idGenerator(),
          orderId: orderId,
          catalogItemId: item.catalogItemId,
          sku: item.sku,
          name: item.name,
          unitPriceMinor: item.unitPriceMinor,
          quantity: item.quantity,
          lineTotalMinor: item.lineTotalMinor,
          customNote: item.customNote,
        ),
    ];

    final paymentLegs = <PaymentLeg>[
      for (var i = 0; i < state.legs.length; i++)
        PaymentLeg(
          id: _idGenerator(),
          orderId: orderId,
          legIndex: i,
          idempotencyKey: _idGenerator(),
          tenderType: state.legs[i].tenderType,
          amountMinor: state.legs[i].amountMinor,
          fsmState: PaymentLegState.initiated,
          fsmRank: PaymentLegState.initiated.rank,
          serverEventSeq: 0,
          createdAtServerMs: nowServerMs,
          updatedAtServerMs: nowServerMs,
        ),
    ];

    try {
      await _walRepository.commitOrderAndLegs(
        order: order,
        lineItems: lineItems,
        legs: paymentLegs,
      );
    } on Object catch (error) {
      emit(state.copyWith(isLocking: false, errorMessage: 'Failed to lock order in WAL: $error'));
      return;
    }

    emit(
      state.copyWith(
        isLocking: false,
        lockedOrderId: orderId,
        lockedLegs: List<PaymentLeg>.unmodifiable(paymentLegs),
        targetRoute: _resolveTargetRoute(state.legs),
        clearErrorMessage: true,
      ),
    );
  }

  Future<OfflineCapSnapshot> _loadOfflineCapSnapshot() {
    return _walRepository.getOfflineCapSnapshot(
      maskedCardHash: null,
      nowMonotonicMs: _clock.monotonicMs,
    );
  }

  int _computeCashRoundingDelta({
    required int preRoundingTotalMinor,
    required List<StagedTenderLeg> legs,
  }) {
    final hasCash = legs.any((leg) => leg.tenderType == TenderType.cash);
    if (!hasCash) {
      return 0;
    }
    return IdrRounding.cashRoundingDelta(preRoundingTotalMinor);
  }

  Map<TenderType, TenderRailAvailability> _evaluateRailAvailability({
    required bool isOnline,
    required bool isEdcConnected,
    required List<StagedTenderLeg> legs,
    required int offlineQueuedCount,
    required int offlineCumulativeExposureMinor,
  }) {
    final edcStagedAmount = legs
        .where((leg) => leg.tenderType == TenderType.edcCard)
        .fold<int>(0, (sum, leg) => sum + leg.amountMinor);

    final result = <TenderType, TenderRailAvailability>{};
    for (final tender in TenderType.values) {
      result[tender] = switch (tender) {
        TenderType.cash => const TenderRailAvailability.available(),
        TenderType.qris || TenderType.ewallet || TenderType.loyaltyWallet =>
          isOnline
              ? const TenderRailAvailability.available()
              : const TenderRailAvailability.unavailable(_offlineReason),
        TenderType.edcCard => _evaluateEdcAvailability(
          isOnline: isOnline,
          isEdcConnected: isEdcConnected,
          edcStagedAmountMinor: edcStagedAmount,
          offlineQueuedCount: offlineQueuedCount,
          offlineCumulativeExposureMinor: offlineCumulativeExposureMinor,
        ),
      };
    }
    return Map<TenderType, TenderRailAvailability>.unmodifiable(result);
  }

  TenderRailAvailability _evaluateEdcAvailability({
    required bool isOnline,
    required bool isEdcConnected,
    required int edcStagedAmountMinor,
    required int offlineQueuedCount,
    required int offlineCumulativeExposureMinor,
  }) {
    if (!isEdcConnected) {
      return const TenderRailAvailability.unavailable(_edcDisconnectedReason);
    }
    if (isOnline) {
      return const TenderRailAvailability.available();
    }
    if (offlineQueuedCount >= PosInvariants.offlineMaxQueuedCount) {
      return const TenderRailAvailability.unavailable('Offline queue cap reached (10)');
    }
    if (edcStagedAmountMinor > PosInvariants.offlineMaxSingleTicketMinor) {
      return const TenderRailAvailability.unavailable(
        'Exceeds offline single-ticket cap (Rp 500.000)',
      );
    }
    if (offlineCumulativeExposureMinor + edcStagedAmountMinor >
        PosInvariants.offlineMaxCumulativeExposureMinor) {
      return const TenderRailAvailability.unavailable(
        'Exceeds offline cumulative exposure cap (Rp 2.000.000)',
      );
    }
    return const TenderRailAvailability.available();
  }

  String _resolveTargetRoute(List<StagedTenderLeg> legs) {
    if (legs.length > 1) {
      return '/checkout/split';
    }
    return switch (legs.first.tenderType) {
      TenderType.cash => '/checkout/cash',
      TenderType.edcCard => '/checkout/edc',
      TenderType.qris => '/checkout/qris',
      TenderType.ewallet => '/checkout/ewallet',
      TenderType.loyaltyWallet => '/checkout/loyalty',
    };
  }

  @override
  Future<void> close() async {
    await _connectivitySubscription?.cancel();
    return super.close();
  }
}
