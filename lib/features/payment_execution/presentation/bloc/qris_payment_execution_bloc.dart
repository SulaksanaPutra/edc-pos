import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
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
       _pollInterval = pollInterval,
       _countdownInterval = countdownInterval,
       _enableAutoPoll = enableAutoPoll,
       super(QrisPaymentExecutionState(amountMinor: amountMinor.minor)) {
    _unpaidLeg.onError = addError;
    on<QrisPaymentExecutionAuthorizationStarted>(_onAuthorizationStarted);
    on<QrisPaymentExecutionStatusCheckRequested>(_onStatusCheckRequested);
    on<QrisPaymentExecutionCountdownTicked>(_onCountdownTicked);
  }

  final PaymentGatewayPort _paymentGateway;
  final DualClock _clock;
  final Money _amount;
  final WalRepositoryPort _walRepository;
  final SavedPaymentBuilder _buildPayment;
  final TenderType _tenderType;
  final UnpaidLegTracker _unpaidLeg;
  final Uuid _uuid;
  final Duration _pollInterval;
  final Duration _countdownInterval;
  final bool _enableAutoPoll;

  Timer? _pollTimer;
  Timer? _countdownTimer;
  int? _startedMonotonicMs;
  int? _lastManualPollMonotonicMs;
  bool _isClosing = false;

  bool _canManualPollAt(int nowMs) => QrisExpiryGuard.canManualPoll(
    lastPollMonotonicMs: _lastManualPollMonotonicMs,
    nowMonotonicMs: nowMs,
  );

  Future<void> _onAuthorizationStarted(
    QrisPaymentExecutionAuthorizationStarted event,
    Emitter<QrisPaymentExecutionState> emit,
  ) async {
    if (isClosed) return;
    _stopTimers();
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

    final PaymentLeg leg;
    try {
      final payment = await _buildPayment(idempotencyKey);
      leg = payment.leg;
      await _walRepository.commitOrderAndLegs(
        order: payment.order,
        lineItems: payment.lineItems,
        legs: <PaymentLeg>[leg],
      );
      _unpaidLeg.leg = leg;
      if (!isClosed) emit(state.copyWith(savedPayment: payment));
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      emit(
        state.copyWith(
          isAuthorizing: false,
          errorMessage: const Notice(NoticeCode.paymentSaveFailed),
        ),
      );
      return;
    }
    if (_isClosing || isClosed) return _unpaidLeg.closeIfUnpaid(PaymentLegState.failed);

    final result = await _paymentGateway.authorize(
      GatewayPaymentRequest(
        orderId: leg.orderId,
        paymentLegId: leg.id,
        idempotencyKey: idempotencyKey,
        tenderType: _tenderType,
        amountMinor: _amount,
      ),
    );
    await _unpaidLeg.saveReference(result.gatewayIntentId);
    await _unpaidLeg.closeIfUnpaid(result.state);
    if (isClosed) return;

    if (result.state == PaymentLegState.paid || result.state == PaymentLegState.settled) {
      emit(
        state.copyWith(
          isAuthorizing: false,
          gatewayIntentId: result.gatewayIntentId,
          qrPayload: result.qrPayload,
          vaNumber: result.vaNumber,
          vaBank: result.vaBank,
          settlementResult: result,
          clearErrorMessage: true,
        ),
      );
      return;
    }

    final isVirtualAccount = _tenderType == TenderType.virtualAccount;
    final paymentCode = (isVirtualAccount ? result.vaNumber : result.qrPayload)?.trim();
    if (paymentCode == null || paymentCode.isEmpty) {
      emit(
        state.copyWith(
          isAuthorizing: false,
          gatewayIntentId: result.gatewayIntentId,
          canCheckStatus: false,
          errorMessage: Notice(
            isVirtualAccount ? NoticeCode.vaUnavailable : NoticeCode.qrUnavailable,
          ),
        ),
      );
      return;
    }

    _startedMonotonicMs = _clock.monotonicMs;
    _lastManualPollMonotonicMs = null;
    emit(
      state.copyWith(
        isAuthorizing: false,
        gatewayIntentId: result.gatewayIntentId,
        qrPayload: isVirtualAccount ? null : paymentCode,
        vaNumber: isVirtualAccount ? paymentCode : null,
        vaBank: isVirtualAccount ? result.vaBank?.trim() : null,
        remainingTtlMs: QrisExpiryGuard.qrTtlMs,
        canCheckStatus: true,
        clearErrorMessage: true,
      ),
    );
    _startTimers();
  }

  Future<void> _onStatusCheckRequested(
    QrisPaymentExecutionStatusCheckRequested event,
    Emitter<QrisPaymentExecutionState> emit,
  ) async {
    if (isClosed || state.isSettled || state.isAuthorizing || state.isPolling || state.isExpired) {
      return;
    }
    final intentId = state.gatewayIntentId;
    if (intentId == null || intentId.isEmpty) return;

    final nowMs = _clock.monotonicMs;
    final isManual = event.isManual;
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
    final isCurrent = state.idempotencyKey == checkedKey;
    if (isCurrent && result.serverEventSeq > 0) {
      await _unpaidLeg.closeIfUnpaid(result.state);
    }
    if (isClosed) return;

    if (result.state == PaymentLegState.paid || result.state == PaymentLegState.settled) {
      _stopTimers();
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
      _stopTimers();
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
    if (isClosed || state.isSettled) {
      return _stopTimers();
    }
    final startedMs = _startedMonotonicMs;
    if (startedMs == null) return;
    final nowMs = _clock.monotonicMs;
    final remaining = QrisExpiryGuard.remainingTtlMs(
      startedMonotonicMs: startedMs,
      nowMonotonicMs: nowMs,
    );
    final canPoll = _canManualPollAt(nowMs);
    if (remaining <= 0) {
      _stopTimers();
      emit(state.copyWith(remainingTtlMs: 0, canCheckStatus: false));
      return;
    }
    if (remaining != state.remainingTtlMs || canPoll != state.canCheckStatus) {
      emit(state.copyWith(remainingTtlMs: remaining, canCheckStatus: canPoll));
    }
  }

  void _startTimers() {
    _stopTimers();
    _countdownTimer = Timer.periodic(_countdownInterval, (_) {
      if (isClosed || state.isSettled) {
        _stopTimers();
        return;
      }
      add(const QrisPaymentExecutionCountdownTicked());
    });

    if (_enableAutoPoll) {
      _pollTimer = Timer.periodic(_pollInterval, (_) {
        if (isClosed || state.isSettled) {
          _stopTimers();
          return;
        }
        add(const QrisPaymentExecutionStatusCheckRequested());
      });
    }
  }

  void _stopTimers() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  @override
  Future<void> close() {
    _isClosing = true;
    _stopTimers();
    return super.close();
  }
}
