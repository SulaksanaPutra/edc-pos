import 'dart:async';

import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/ledger/unpaid_code_canceller.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/application/split_payment_code.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class CodePaymentCollector {
  CodePaymentCollector({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
    required DualClock dualClock,
    Duration tickInterval = const Duration(seconds: 1),
  }) : _walRepository = walRepository,
       _paymentGateway = paymentGateway,
       _dualClock = dualClock,
       _tickInterval = tickInterval;

  static const int _ticksPerCheck = 3;

  final WalRepositoryPort _walRepository;
  final PaymentGatewayPort _paymentGateway;
  final DualClock _dualClock;
  final Duration _tickInterval;

  Timer? _timer;
  Completer<void>? _nextTick;
  int? _lastManualCheckMs;
  bool _isCheckRequested = false;
  bool _isCancelRequested = false;
  bool _isClosed = false;

  void requestCheck() {
    if (!_canCheckNow) return;
    _lastManualCheckMs = _dualClock.monotonicMs;
    _isCheckRequested = true;
    _wake();
  }

  void cancel() {
    _isCancelRequested = true;
    _wake();
  }

  void close() {
    _isClosed = true;
    cancel();
  }

  bool get _canCheckNow => QrisExpiryGuard.canManualPoll(
    lastPollMonotonicMs: _lastManualCheckMs,
    nowMonotonicMs: _dualClock.monotonicMs,
  );

  Future<PaymentLeg> collect({
    required PaymentLeg leg,
    required void Function(SplitPaymentCode code) onCode,
  }) async {
    _isCancelRequested = _isClosed;
    _isCheckRequested = false;
    _lastManualCheckMs = null;
    final answer = await _paymentGateway.authorize(
      GatewayPaymentRequest(
        orderId: leg.orderId,
        paymentLegId: leg.id,
        idempotencyKey: leg.idempotencyKey,
        tenderType: leg.tenderType,
        amountMinor: leg.amountMinor,
      ),
    );
    final pending = leg.copyWith(gatewayIntentId: answer.gatewayIntentId);
    await _walRepository.updatePaymentLeg(pending);
    if (answer.state != PaymentLegState.inFlight) {
      return _finish(pending, answer);
    }
    return _finish(pending, await _waitForCustomer(pending, answer, onCode));
  }

  Future<GatewayPaymentResult> _waitForCustomer(
    PaymentLeg leg,
    GatewayPaymentResult answer,
    void Function(SplitPaymentCode code) onCode,
  ) async {
    final isVirtualAccount = leg.tenderType == TenderType.virtualAccount;
    final value = (isVirtualAccount ? answer.vaNumber : answer.qrPayload)?.trim() ?? '';
    final startedMs = _dualClock.monotonicMs;
    var remainingMs = QrisExpiryGuard.qrTtlMs;
    void show({bool isCancelling = false}) => onCode(
      SplitPaymentCode(
        tenderType: leg.tenderType,
        amount: leg.amountMinor,
        value: value,
        bank: answer.vaBank?.trim(),
        remainingTtlMs: remainingMs,
        canCheckStatus: _canCheckNow,
        isCancelling: isCancelling,
      ),
    );

    for (var tick = 1; value.isNotEmpty && remainingMs > 0 && !_isCancelRequested; tick++) {
      show();
      await _waitForTick();
      if (!_isCancelRequested && (_isCheckRequested || tick % _ticksPerCheck == 0)) {
        _isCheckRequested = false;
        final status = await _paymentGateway.queryStatus(
          idempotencyKey: leg.idempotencyKey,
          gatewayIntentId: leg.gatewayIntentId,
        );
        if (!_isCancelRequested && _isFinal(status)) return status;
      }
      remainingMs = QrisExpiryGuard.remainingTtlMs(
        startedMonotonicMs: startedMs,
        nowMonotonicMs: _dualClock.monotonicMs,
      );
    }
    if (value.isNotEmpty) show(isCancelling: true);
    return UnpaidCodeCanceller(
      walRepository: _walRepository,
      paymentGateway: _paymentGateway,
    ).cancel(leg);
  }

  Future<void> _waitForTick() async {
    final next = _nextTick = Completer<void>();
    _timer = Timer(_tickInterval, _wake);
    await next.future;
  }

  void _wake() {
    _timer?.cancel();
    final next = _nextTick;
    if (next != null && !next.isCompleted) next.complete();
  }

  static bool _isPaid(PaymentLegState state) =>
      state == PaymentLegState.paid || state == PaymentLegState.settled;

  static bool _isUnpaid(PaymentLegState state) =>
      state == PaymentLegState.failed ||
      state == PaymentLegState.expired ||
      state == PaymentLegState.reversed;

  static bool _isFinal(GatewayPaymentResult result) =>
      _isPaid(result.state) || (_isUnpaid(result.state) && result.serverEventSeq > 0);

  PaymentLeg _finish(PaymentLeg leg, GatewayPaymentResult result) => PaymentLegFsm.applyTransition(
    leg: leg,
    next: _isPaid(result.state)
        ? PaymentLegState.paid
        : _isUnpaid(result.state)
        ? PaymentLegState.failed
        : PaymentLegState.unknownTimeout,
    incomingSeq: result.serverEventSeq > leg.serverEventSeq
        ? result.serverEventSeq
        : leg.serverEventSeq + 1,
    updatedAtServerMs: _dualClock.serverSyncedMs,
  ).copyWith(approvalCode: result.approvalCode);
}
