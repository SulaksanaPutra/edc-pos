import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/qris_cancel_status.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/application/qris_payment_timers.dart';
import 'package:pos/features/payment_execution/application/saved_payment.dart';
import 'package:pos/features/payment_execution/application/unpaid_leg_tracker.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_state.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:uuid/uuid.dart';

export 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_event.dart';
export 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_state.dart';

class QrisPaymentExecutionBloc extends Bloc<QrisPaymentExecutionEvent, QrisPaymentExecutionState> {
  QrisPaymentExecutionBloc({
    required PaymentGatewayPort paymentGateway,
    required DualClock clock,
    required WalRepositoryPort walRepository,
    required SavedPaymentBuilder buildPayment,
    required TenderType tenderType,
    required Money amountMinor,
    Uuid? uuid,
    Duration pollInterval = const Duration(seconds: 3),
    Duration countdownInterval = const Duration(seconds: 1),
    bool enableAutoPoll = true,
  }) : _paymentGateway = paymentGateway,
       _clock = clock,
       _amount = amountMinor,
       _walRepository = walRepository,
       _buildPayment = buildPayment,
       _unpaidLeg = UnpaidLegTracker(walRepository: walRepository, clock: clock),
       _tenderType = tenderType,
       _uuid = uuid ?? const Uuid(),
       _timers = QrisPaymentTimers(
         countdownInterval: countdownInterval,
         pollInterval: enableAutoPoll ? pollInterval : null,
       ),
       super(QrisPaymentExecutionState(amountMinor: amountMinor.minor)) {
    _unpaidLeg.onError = addError;
    on<QrisPaymentExecutionAuthorizationStarted>(_onAuthorizationStarted);
    on<QrisPaymentExecutionStatusCheckRequested>(_onStatusCheckRequested);
    on<QrisPaymentExecutionCountdownTicked>(_onCountdownTicked);
    on<QrisPaymentExecutionCancelled>(_onCancelled);
  }

  final PaymentGatewayPort _paymentGateway;
  final DualClock _clock;
  final Money _amount;
  final WalRepositoryPort _walRepository;
  final SavedPaymentBuilder _buildPayment;
  final TenderType _tenderType;
  final UnpaidLegTracker _unpaidLeg;
  final Uuid _uuid;
  final QrisPaymentTimers _timers;

  int? _startedMonotonicMs;
  int? _lastManualPollMonotonicMs;
  bool _isClosing = false;

  void _addIfOpen(QrisPaymentExecutionEvent event) {
    if (!isClosed) add(event);
  }

  bool _canManualPollAt(int nowMs) =>
      !state.isExpired &&
      QrisExpiryGuard.canManualPoll(
        lastPollMonotonicMs: _lastManualPollMonotonicMs,
        nowMonotonicMs: nowMs,
      );

  Future<void> _onAuthorizationStarted(
    QrisPaymentExecutionAuthorizationStarted event,
    Emitter<QrisPaymentExecutionState> emit,
  ) async {
    if (isClosed || state.isSettled || state.isAuthorizing) return;
    _timers.stop();
    if (await _isPreviousCodePaid(emit)) return;
    if (isClosed) return;
    if (state.isCancelling) return _cancelCode(emit);
    final idempotencyKey = _uuid.v7();
    emit(
      state.copyWith(
        idempotencyKey: idempotencyKey,
        isAuthorizing: true,
        isPolling: false,
        canCheckStatus: false,
        remainingTtlMs: QrisExpiryGuard.qrTtlMs,
        clearGatewayIntentId: true,
        clearQrPayload: true,
        clearVaNumber: true,
        clearVaBank: true,
        clearErrorMessage: true,
      ),
    );

    final SavedPayment payment;
    try {
      payment = await _buildPayment(idempotencyKey);
      await _walRepository.commitOrderAndLegs(
        order: payment.order,
        lineItems: payment.lineItems,
        legs: <PaymentLeg>[payment.leg],
      );
      _unpaidLeg.leg = payment.leg;
      if (!isClosed) emit(state.copyWith(savedPayment: payment));
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      if (state.isCancelling) return _cancelCode(emit);
      emit(
        state.copyWith(
          isAuthorizing: false,
          errorMessage: const Notice(NoticeCode.paymentSaveFailed),
        ),
      );
      return;
    }
    if (_isClosing || isClosed || state.isCancelling) {
      await _unpaidLeg.closeIfUnpaid(PaymentLegState.failed);
      return _cancelCode(emit);
    }

    final result = await _paymentGateway.authorize(
      GatewayPaymentRequest(
        orderId: payment.order.id,
        paymentLegId: payment.leg.id,
        idempotencyKey: idempotencyKey,
        tenderType: _tenderType,
        amountMinor: _amount,
        resellerId: payment.order.resellerId,
      ),
    );
    await _unpaidLeg.saveReference(result.gatewayIntentId);
    await _unpaidLeg.closeIfUnpaid(result.state);
    if (!_isPaid(result) && (_isClosing || isClosed || state.isCancelling)) {
      return _cancelCode(emit);
    }
    if (isClosed) return;
    final next = state.withPaymentCode(
      result,
      isVirtualAccount: _tenderType == TenderType.virtualAccount,
    );
    if (next.canCheckStatus) {
      _startedMonotonicMs = _clock.monotonicMs;
      _lastManualPollMonotonicMs = null;
      _startTimers();
    }
    emit(next);
  }

  void _startTimers() => _timers.start(
    onCountdown: () => _addIfOpen(const QrisPaymentExecutionCountdownTicked()),
    onPoll: () => _addIfOpen(const QrisPaymentExecutionStatusCheckRequested()),
  );

  Future<bool> _isPreviousCodePaid(Emitter<QrisPaymentExecutionState> emit) async {
    final intentId = state.gatewayIntentId;
    if (_unpaidLeg.leg == null || intentId == null || intentId.isEmpty) return false;
    emit(state.copyWith(isAuthorizing: true, canCheckStatus: false, clearErrorMessage: true));
    var result = await _paymentGateway.queryStatus(
      idempotencyKey: state.idempotencyKey,
      gatewayIntentId: intentId,
    );
    if (!_isPaid(result)) {
      if (result.serverEventSeq > 0) await _unpaidLeg.closeIfUnpaid(result.state);
      result = await _unpaidLeg.cancelCode(_paymentGateway);
      if (!_isPaid(result)) return false;
    }
    if (!isClosed && !state.isSettled) {
      emit(state.copyWith(isAuthorizing: false, settlementResult: result));
    }
    return true;
  }

  static bool _isPaid(GatewayPaymentResult result) =>
      result.state == PaymentLegState.paid || result.state == PaymentLegState.settled;

  Future<void> _onCancelled(
    QrisPaymentExecutionCancelled event,
    Emitter<QrisPaymentExecutionState> emit,
  ) async {
    if (isClosed || state.isSettled || state.isCancelling || state.isCancelled) return;
    emit(state.copyWith(cancelStatus: QrisCancelStatus.cancelling));
    if (!state.isAuthorizing) await _cancelCode(emit);
  }

  Future<void> _cancelCode(Emitter<QrisPaymentExecutionState> emit) async {
    _timers.stop();
    final result = await _unpaidLeg.cancelCode(_paymentGateway);
    if (isClosed || _isClosing) return;
    emit(state.withCancelResult(result));
    if (state.cancelStatus == QrisCancelStatus.unconfirmed) _startTimers();
  }

  bool _isLateCheckAllowedAt(int nowMs) => QrisExpiryGuard.canCheckAfterExpiry(
    startedMonotonicMs: _startedMonotonicMs,
    nowMonotonicMs: nowMs,
  );

  Future<void> _onStatusCheckRequested(
    QrisPaymentExecutionStatusCheckRequested event,
    Emitter<QrisPaymentExecutionState> emit,
  ) async {
    if (isClosed || state.isSettled || state.isAuthorizing || state.isPolling) return;
    final nowMs = _clock.monotonicMs;
    final isManual = event.isManual;
    if (state.isExpired && (isManual || !_isLateCheckAllowedAt(nowMs))) return _timers.stop();
    final intentId = state.gatewayIntentId;
    if (intentId == null || intentId.isEmpty) return;

    if (isManual && !_canManualPollAt(nowMs)) {
      emit(state.copyWith(canCheckStatus: false));
      return;
    }
    if (isManual) _lastManualPollMonotonicMs = nowMs;

    emit(
      state.copyWith(
        isPolling: true,
        canCheckStatus: !isManual && state.canCheckStatus,
        clearErrorMessage: isManual,
      ),
    );

    final checkedKey = state.idempotencyKey;
    final checkedPayment = state.savedPayment;
    final result = await _paymentGateway.queryStatus(
      idempotencyKey: checkedKey,
      gatewayIntentId: intentId,
    );
    if (_unpaidLeg.isCancelling(checkedKey)) return;
    final isCurrent = state.idempotencyKey == checkedKey;
    if (isCurrent && result.serverEventSeq > 0) {
      await _unpaidLeg.closeIfUnpaid(result.state);
    }
    if (isClosed) return;

    if (_isPaid(result)) {
      _timers.stop();
      emit(
        state.copyWith(
          isPolling: false,
          idempotencyKey: checkedKey,
          savedPayment: checkedPayment,
          settlementResult: result,
          clearErrorMessage: true,
        ),
      );
      return;
    }
    if (!isCurrent) return;

    if (result.state == PaymentLegState.failed || result.state == PaymentLegState.expired) {
      _timers.stop();
      emit(
        state.copyWith(
          isPolling: false,
          remainingTtlMs: result.state == PaymentLegState.expired ? 0 : state.remainingTtlMs,
          errorMessage: Notice(
            result.state == PaymentLegState.expired
                ? NoticeCode.paymentExpired
                : NoticeCode.paymentNotCompleted,
          ),
        ),
      );
      return;
    }

    if (result.state == PaymentLegState.unknownTimeout) {
      emit(
        state.copyWith(
          isPolling: false,
          canCheckStatus: _canManualPollAt(_clock.monotonicMs),
          errorMessage: const Notice(NoticeCode.paymentStatusUnavailable),
        ),
      );
      return;
    }

    emit(state.copyWith(isPolling: false, canCheckStatus: _canManualPollAt(_clock.monotonicMs)));
  }

  void _onCountdownTicked(
    QrisPaymentExecutionCountdownTicked event,
    Emitter<QrisPaymentExecutionState> emit,
  ) {
    if (isClosed || state.isSettled) return _timers.stop();
    final startedMs = _startedMonotonicMs;
    if (startedMs == null) return;
    final nowMs = _clock.monotonicMs;
    final remaining = QrisExpiryGuard.remainingTtlMs(
      startedMonotonicMs: startedMs,
      nowMonotonicMs: nowMs,
    );
    final canPoll = _canManualPollAt(nowMs);
    if (remaining <= 0) {
      _timers.stopCountdown();
      emit(state.copyWith(remainingTtlMs: 0, canCheckStatus: false));
      return;
    }
    if (remaining != state.remainingTtlMs || canPoll != state.canCheckStatus) {
      emit(state.copyWith(remainingTtlMs: remaining, canCheckStatus: canPoll));
    }
  }

  @override
  Future<void> close() {
    _isClosing = true;
    _timers.stop();
    if (!state.isSettled && !state.isAuthorizing && !state.isCancelling) {
      unawaited(_unpaidLeg.cancelCode(_paymentGateway));
    }
    return super.close();
  }
}
