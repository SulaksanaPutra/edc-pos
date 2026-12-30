import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_state.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:uuid/uuid.dart';

export 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_event.dart';
export 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_state.dart';

class QrisPaymentExecutionBloc extends Bloc<QrisPaymentExecutionEvent, QrisPaymentExecutionState> {
  QrisPaymentExecutionBloc({
    required PaymentGatewayPort paymentGateway,
    required DualClock clock,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required int amountMinor,
    Uuid? uuid,
    Duration pollInterval = const Duration(seconds: 3),
    Duration countdownInterval = const Duration(seconds: 1),
    bool enableAutoPoll = true,
  }) : _paymentGateway = paymentGateway,
       _clock = clock,
       _orderId = orderId,
       _paymentLegId = paymentLegId,
       _tenderType = tenderType,
       _uuid = uuid ?? const Uuid(),
       _pollInterval = pollInterval,
       _countdownInterval = countdownInterval,
       _enableAutoPoll = enableAutoPoll,
       super(QrisPaymentExecutionState(amountMinor: amountMinor)) {
    on<QrisPaymentExecutionAuthorizationStarted>(_onAuthorizationStarted);
    on<QrisPaymentExecutionStatusCheckRequested>(_onStatusCheckRequested);
    on<QrisPaymentExecutionCountdownTicked>(_onCountdownTicked);
  }

  final PaymentGatewayPort _paymentGateway;
  final DualClock _clock;
  final String _orderId;
  final String _paymentLegId;
  final TenderType _tenderType;
  final Uuid _uuid;
  final Duration _pollInterval;
  final Duration _countdownInterval;
  final bool _enableAutoPoll;

  Timer? _pollTimer;
  Timer? _countdownTimer;
  int? _startedMonotonicMs;
  int? _lastManualPollMonotonicMs;

  Future<void> _onAuthorizationStarted(
    QrisPaymentExecutionAuthorizationStarted event,
    Emitter<QrisPaymentExecutionState> emit,
  ) async {
    if (isClosed) {
      return;
    }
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

    final result = await _paymentGateway.authorize(
      GatewayPaymentRequest(
        orderId: _orderId,
        paymentLegId: _paymentLegId,
        idempotencyKey: idempotencyKey,
        tenderType: _tenderType,
        amountMinor: Money(state.amountMinor),
      ),
    );
    if (isClosed) {
      return;
    }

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

    if (_tenderType == TenderType.virtualAccount) {
      final vaNumber = result.vaNumber?.trim();
      if (vaNumber == null || vaNumber.isEmpty) {
        emit(
          state.copyWith(
            isAuthorizing: false,
            gatewayIntentId: result.gatewayIntentId,
            clearVaNumber: true,
            clearVaBank: true,
            canCheckStatus: false,
            errorMessage:
                result.errorMessage ??
                result.errorCode ??
                'Unable to generate a Virtual Account number right now.',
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
          vaNumber: vaNumber,
          vaBank: result.vaBank?.trim(),
          remainingTtlMs: QrisExpiryGuard.qrTtlMs,
          canCheckStatus: true,
          clearErrorMessage: true,
        ),
      );
      _startTimers();
      return;
    }

    final qrPayload = result.qrPayload?.trim();
    if (qrPayload == null || qrPayload.isEmpty) {
      emit(
        state.copyWith(
          isAuthorizing: false,
          gatewayIntentId: result.gatewayIntentId,
          clearQrPayload: true,
          canCheckStatus: false,
          errorMessage:
              result.errorMessage ??
              result.errorCode ??
              'Payment gateway did not return a dynamic QRIS payload.',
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
        qrPayload: qrPayload,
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
    if (intentId == null || intentId.isEmpty) {
      return;
    }

    final nowMs = _clock.monotonicMs;
    final isManual = event.isManual;
    if (isManual &&
        !QrisExpiryGuard.canManualPoll(
          lastPollMonotonicMs: _lastManualPollMonotonicMs,
          nowMonotonicMs: nowMs,
        )) {
      emit(state.copyWith(canCheckStatus: false));
      return;
    }
    if (isManual) {
      _lastManualPollMonotonicMs = nowMs;
    }

    emit(
      state.copyWith(
        isPolling: true,
        canCheckStatus: !isManual && state.canCheckStatus,
        clearErrorMessage: isManual,
      ),
    );

    final result = await _paymentGateway.queryStatus(
      idempotencyKey: state.idempotencyKey,
      gatewayIntentId: intentId,
    );
    if (isClosed) {
      return;
    }

    if (result.state == PaymentLegState.paid || result.state == PaymentLegState.settled) {
      _stopTimers();
      emit(state.copyWith(isPolling: false, settlementResult: result, clearErrorMessage: true));
      return;
    }

    if (result.state == PaymentLegState.failed || result.state == PaymentLegState.expired) {
      _stopTimers();
      emit(
        state.copyWith(
          isPolling: false,
          remainingTtlMs: result.state == PaymentLegState.expired ? 0 : state.remainingTtlMs,
          errorMessage:
              result.errorMessage ??
              result.errorCode ??
              'Payment ${result.state.wireValue} by gateway.',
        ),
      );
      return;
    }

    if (result.state == PaymentLegState.unknownTimeout) {
      emit(
        state.copyWith(
          isPolling: false,
          canCheckStatus: QrisExpiryGuard.canManualPoll(
            lastPollMonotonicMs: _lastManualPollMonotonicMs,
            nowMonotonicMs: _clock.monotonicMs,
          ),
          errorMessage:
              result.errorMessage ??
              result.errorCode ??
              'Gateway unreachable while checking payment status.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        isPolling: false,
        canCheckStatus: QrisExpiryGuard.canManualPoll(
          lastPollMonotonicMs: _lastManualPollMonotonicMs,
          nowMonotonicMs: _clock.monotonicMs,
        ),
      ),
    );
  }

  void _onCountdownTicked(
    QrisPaymentExecutionCountdownTicked event,
    Emitter<QrisPaymentExecutionState> emit,
  ) {
    if (isClosed || state.isSettled) {
      _stopTimers();
      return;
    }
    final startedMs = _startedMonotonicMs;
    if (startedMs == null) {
      return;
    }
    final nowMs = _clock.monotonicMs;
    final remaining = QrisExpiryGuard.remainingTtlMs(
      startedMonotonicMs: startedMs,
      nowMonotonicMs: nowMs,
    );
    final canPoll = QrisExpiryGuard.canManualPoll(
      lastPollMonotonicMs: _lastManualPollMonotonicMs,
      nowMonotonicMs: nowMs,
    );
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
    _stopTimers();
    return super.close();
  }
}
