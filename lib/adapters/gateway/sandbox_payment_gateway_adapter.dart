import 'dart:async';

import 'package:aegistill_mpos/adapters/chaos/fault_injection_registry.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/ports/payment_gateway_port.dart';

/// Simulated webhook delivery emitted by [SandboxPaymentGatewayAdapter].
class SandboxWebhookEvent {
  const SandboxWebhookEvent({
    required this.gatewayIntentId,
    required this.orderId,
    required this.paymentLegId,
    required this.state,
    required this.serverEventSeq,
    required this.timestampMs,
    this.isOutOfOrder = false,
    this.isLatePostExpiry = false,
  });

  final String gatewayIntentId;
  final String orderId;
  final String paymentLegId;
  final PaymentLegState state;
  final int serverEventSeq;
  final int timestampMs;
  final bool isOutOfOrder;
  final bool isLatePostExpiry;
}

class _SandboxIntentRecord {
  _SandboxIntentRecord({
    required this.gatewayIntentId,
    required this.orderId,
    required this.paymentLegId,
    required this.initialIdempotencyKey,
    required this.tenderType,
    required this.amountMinor,
    required this.batchId,
    required this.state,
    required this.serverEventSeq,
    this.approvalCode,
    this.qrPayload,
    this.countedInClearing = false,
  });

  final String gatewayIntentId;
  final String orderId;
  final String paymentLegId;
  final String initialIdempotencyKey;
  final TenderType tenderType;
  final int amountMinor;
  final String batchId;
  PaymentLegState state;
  int serverEventSeq;
  String? approvalCode;
  String? qrPayload;
  bool countedInClearing;
  int refundedMinor = 0;
}

/// In-process staging [PaymentGatewayPort] wired to [FaultInjectionRegistry].
///
/// Must never be transitively imported by `lib/main_production.dart` (SEC-01).
class SandboxPaymentGatewayAdapter implements PaymentGatewayPort {
  SandboxPaymentGatewayAdapter({
    FaultInjectionRegistry? faultRegistry,
    DualClock? clock,
    this.defaultBatchId = 'BATCH-SIM-001',
    this.eodMismatchDeltaMinor = 1000,
    this.autoSettleQris = true,
  }) : _faultRegistry = faultRegistry ?? FaultInjectionRegistry(),
       _clock = clock ?? FakeDualClock();

  final FaultInjectionRegistry _faultRegistry;
  final DualClock _clock;
  final String defaultBatchId;
  final int eodMismatchDeltaMinor;
  final bool autoSettleQris;

  final Map<String, GatewayPaymentResult> _idempotencyCache = <String, GatewayPaymentResult>{};
  final Map<String, _SandboxIntentRecord> _intentsById = <String, _SandboxIntentRecord>{};
  final Map<String, String> _intentIdByKey = <String, String>{};
  final Map<String, int> _legsPerOrder = <String, int>{};
  final List<SandboxWebhookEvent> _emittedWebhooks = <SandboxWebhookEvent>[];
  final StreamController<SandboxWebhookEvent> _webhookController =
      StreamController<SandboxWebhookEvent>.broadcast();

  int _sequence = 0;
  int _intentCounter = 0;
  int _duplicateRetryCount = 0;
  int _cardClearingMinor = 0;
  int _qrisWalletClearingMinor = 0;

  /// Broadcast stream of simulated gateway webhook notifications.
  Stream<SandboxWebhookEvent> get webhookStream => _webhookController.stream;

  /// Unmodifiable history of all emitted webhook events.
  List<SandboxWebhookEvent> get emittedWebhooks =>
      List<SandboxWebhookEvent>.unmodifiable(_emittedWebhooks);

  /// Number of calls deduplicated by an existing `idempotencyKey`.
  int get duplicateRetryCount => _duplicateRetryCount;

  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) async {
    final cached = _checkIdempotency(request.idempotencyKey);
    if (cached != null) {
      return cached;
    }

    final legIndex = _recordOrderLeg(request.orderId);
    final intentId = _nextIntentId(request.tenderType);
    final seq = _nextSeq();

    if (_faultRegistry.hasChargeTimeoutUnknownOutcome) {
      final result = GatewayPaymentResult(
        state: PaymentLegState.unknownTimeout,
        serverEventSeq: seq,
        gatewayIntentId: intentId,
        errorCode: 'NET_CHARGE_TIMEOUT',
        errorMessage: PanMasker.sanitize(
          'Gateway timeout for ${request.paymentLegId}; outcome unknown',
        ),
      );
      _storeIntent(
        _SandboxIntentRecord(
          gatewayIntentId: intentId,
          orderId: request.orderId,
          paymentLegId: request.paymentLegId,
          initialIdempotencyKey: request.idempotencyKey,
          tenderType: request.tenderType,
          amountMinor: request.amountMinor,
          batchId: defaultBatchId,
          state: PaymentLegState.unknownTimeout,
          serverEventSeq: seq,
        ),
      );
      _cacheResult(request.idempotencyKey, intentId, result);
      return result;
    }

    if (_shouldDeclineSplitLeg2(request.paymentLegId, legIndex)) {
      final result = GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: seq,
        gatewayIntentId: intentId,
        errorCode: 'LEDGER_SPLIT_LEG2_DECLINE',
        errorMessage: 'Split-tender leg 2 declined by sandbox fault injection',
      );
      _storeIntent(
        _SandboxIntentRecord(
          gatewayIntentId: intentId,
          orderId: request.orderId,
          paymentLegId: request.paymentLegId,
          initialIdempotencyKey: request.idempotencyKey,
          tenderType: request.tenderType,
          amountMinor: request.amountMinor,
          batchId: defaultBatchId,
          state: PaymentLegState.failed,
          serverEventSeq: seq,
        ),
      );
      _cacheResult(request.idempotencyKey, intentId, result);
      return result;
    }

    if (request.tenderType == TenderType.qris &&
        (_faultRegistry.hasDelayedQrisWebhookPostExpiry || !autoSettleQris)) {
      final qrPayload = _buildQrPayload(intentId, request.amountMinor);
      final record = _SandboxIntentRecord(
        gatewayIntentId: intentId,
        orderId: request.orderId,
        paymentLegId: request.paymentLegId,
        initialIdempotencyKey: request.idempotencyKey,
        tenderType: request.tenderType,
        amountMinor: request.amountMinor,
        batchId: defaultBatchId,
        state: PaymentLegState.inFlight,
        serverEventSeq: seq,
        qrPayload: qrPayload,
      );
      _storeIntent(record);
      final result = GatewayPaymentResult(
        state: PaymentLegState.inFlight,
        serverEventSeq: seq,
        gatewayIntentId: intentId,
        qrPayload: qrPayload,
      );
      _cacheResult(request.idempotencyKey, intentId, result);
      return result;
    }

    final approvalCode = _approvalCodeFor(seq);
    final qrPayload = request.tenderType == TenderType.qris
        ? _buildQrPayload(intentId, request.amountMinor)
        : null;
    final record = _SandboxIntentRecord(
      gatewayIntentId: intentId,
      orderId: request.orderId,
      paymentLegId: request.paymentLegId,
      initialIdempotencyKey: request.idempotencyKey,
      tenderType: request.tenderType,
      amountMinor: request.amountMinor,
      batchId: defaultBatchId,
      state: PaymentLegState.paid,
      serverEventSeq: seq,
      approvalCode: approvalCode,
      qrPayload: qrPayload,
      countedInClearing: true,
    );
    _storeIntent(record);
    _addToClearing(request.tenderType, request.amountMinor);
    _emitWebhook(record, PaymentLegState.paid, seq);

    if (_faultRegistry.hasOutOfOrderPendingAfterPaid) {
      _emitWebhook(record, PaymentLegState.inFlight, seq, isOutOfOrder: true);
    }

    final result = GatewayPaymentResult(
      state: PaymentLegState.paid,
      serverEventSeq: seq,
      gatewayIntentId: intentId,
      approvalCode: approvalCode,
      qrPayload: qrPayload,
    );
    _cacheResult(request.idempotencyKey, intentId, result);
    return result;
  }

  @override
  Future<GatewayPaymentResult> hold(GatewayPaymentRequest request) async {
    final cached = _checkIdempotency(request.idempotencyKey);
    if (cached != null) {
      return cached;
    }

    final legIndex = _recordOrderLeg(request.orderId);
    final intentId = _nextIntentId(request.tenderType);
    final seq = _nextSeq();

    if (_faultRegistry.hasConcurrentWalletSpendRace &&
        request.tenderType == TenderType.loyaltyWallet) {
      final result = GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: seq,
        gatewayIntentId: intentId,
        errorCode: 'LEDGER_WALLET_RACE',
        errorMessage: 'Concurrent loyalty wallet spend conflict detected',
      );
      _storeIntent(
        _SandboxIntentRecord(
          gatewayIntentId: intentId,
          orderId: request.orderId,
          paymentLegId: request.paymentLegId,
          initialIdempotencyKey: request.idempotencyKey,
          tenderType: request.tenderType,
          amountMinor: request.amountMinor,
          batchId: defaultBatchId,
          state: PaymentLegState.failed,
          serverEventSeq: seq,
        ),
      );
      _cacheResult(request.idempotencyKey, intentId, result);
      return result;
    }

    if (_shouldDeclineSplitLeg2(request.paymentLegId, legIndex)) {
      final result = GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: seq,
        gatewayIntentId: intentId,
        errorCode: 'LEDGER_SPLIT_LEG2_DECLINE',
        errorMessage: 'Split-tender leg 2 hold declined by fault injection',
      );
      _storeIntent(
        _SandboxIntentRecord(
          gatewayIntentId: intentId,
          orderId: request.orderId,
          paymentLegId: request.paymentLegId,
          initialIdempotencyKey: request.idempotencyKey,
          tenderType: request.tenderType,
          amountMinor: request.amountMinor,
          batchId: defaultBatchId,
          state: PaymentLegState.failed,
          serverEventSeq: seq,
        ),
      );
      _cacheResult(request.idempotencyKey, intentId, result);
      return result;
    }

    final approvalCode = _approvalCodeFor(seq);
    final qrPayload = request.tenderType == TenderType.qris
        ? _buildQrPayload(intentId, request.amountMinor)
        : null;
    final record = _SandboxIntentRecord(
      gatewayIntentId: intentId,
      orderId: request.orderId,
      paymentLegId: request.paymentLegId,
      initialIdempotencyKey: request.idempotencyKey,
      tenderType: request.tenderType,
      amountMinor: request.amountMinor,
      batchId: defaultBatchId,
      state: PaymentLegState.held,
      serverEventSeq: seq,
      approvalCode: approvalCode,
      qrPayload: qrPayload,
    );
    _storeIntent(record);
    _emitWebhook(record, PaymentLegState.held, seq);

    final result = GatewayPaymentResult(
      state: PaymentLegState.held,
      serverEventSeq: seq,
      gatewayIntentId: intentId,
      approvalCode: approvalCode,
      qrPayload: qrPayload,
    );
    _cacheResult(request.idempotencyKey, intentId, result);
    return result;
  }

  @override
  Future<GatewayPaymentResult> commitHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) async {
    final cached = _checkIdempotency(idempotencyKey);
    if (cached != null) {
      return cached;
    }

    final record = _intentsById[gatewayIntentId];
    final seq = _nextSeq();
    if (record == null) {
      final missing = GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: seq,
        gatewayIntentId: gatewayIntentId,
        errorCode: 'INTENT_NOT_FOUND',
        errorMessage: 'No held intent found for $gatewayIntentId',
      );
      _cacheResult(idempotencyKey, gatewayIntentId, missing);
      return missing;
    }

    if (record.state != PaymentLegState.held) {
      final invalid = GatewayPaymentResult(
        state: record.state,
        serverEventSeq: record.serverEventSeq,
        gatewayIntentId: gatewayIntentId,
        errorCode: 'HOLD_NOT_ACTIVE',
        errorMessage: 'Intent $gatewayIntentId is not in HELD state',
      );
      _cacheResult(idempotencyKey, gatewayIntentId, invalid);
      return invalid;
    }

    record
      ..state = PaymentLegState.paid
      ..serverEventSeq = seq;
    if (!record.countedInClearing) {
      record.countedInClearing = true;
      _addToClearing(record.tenderType, record.amountMinor);
    }
    _emitWebhook(record, PaymentLegState.paid, seq);

    if (_faultRegistry.hasOutOfOrderPendingAfterPaid) {
      _emitWebhook(record, PaymentLegState.inFlight, seq, isOutOfOrder: true);
    }

    final result = GatewayPaymentResult(
      state: PaymentLegState.paid,
      serverEventSeq: seq,
      gatewayIntentId: gatewayIntentId,
      approvalCode: record.approvalCode,
      qrPayload: record.qrPayload,
    );
    _cacheResult(idempotencyKey, gatewayIntentId, result);
    return result;
  }

  @override
  Future<GatewayPaymentResult> releaseHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) async {
    final cached = _checkIdempotency(idempotencyKey);
    if (cached != null) {
      return cached;
    }

    final record = _intentsById[gatewayIntentId];
    final seq = _nextSeq();
    if (record == null) {
      final missing = GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: seq,
        gatewayIntentId: gatewayIntentId,
        errorCode: 'INTENT_NOT_FOUND',
        errorMessage: 'No held intent found for $gatewayIntentId',
      );
      _cacheResult(idempotencyKey, gatewayIntentId, missing);
      return missing;
    }

    record
      ..state = PaymentLegState.reversed
      ..serverEventSeq = seq;
    _emitWebhook(record, PaymentLegState.reversed, seq);

    final result = GatewayPaymentResult(
      state: PaymentLegState.reversed,
      serverEventSeq: seq,
      gatewayIntentId: gatewayIntentId,
    );
    _cacheResult(idempotencyKey, gatewayIntentId, result);
    return result;
  }

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async {
    final resolvedId = gatewayIntentId ?? _intentIdByKey[idempotencyKey];
    final record = resolvedId == null ? null : _intentsById[resolvedId];
    if (record == null) {
      return GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: _sequence,
        errorCode: 'NOT_FOUND',
        errorMessage: 'No transaction found for status inquiry',
      );
    }
    return GatewayPaymentResult(
      state: record.state,
      serverEventSeq: record.serverEventSeq,
      gatewayIntentId: record.gatewayIntentId,
      approvalCode: record.approvalCode,
      qrPayload: record.qrPayload,
    );
  }

  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) async {
    final cached = _checkIdempotency(idempotencyKey);
    if (cached != null) {
      return cached;
    }

    final record = _intentsById[gatewayIntentId];
    final seq = _nextSeq();
    if (record == null) {
      final missing = GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: seq,
        gatewayIntentId: gatewayIntentId,
        errorCode: 'INTENT_NOT_FOUND',
        errorMessage: 'No intent found to void for $gatewayIntentId',
      );
      _cacheResult(idempotencyKey, gatewayIntentId, missing);
      return missing;
    }

    if (record.state == PaymentLegState.settled) {
      final blocked = GatewayPaymentResult(
        state: PaymentLegState.settled,
        serverEventSeq: record.serverEventSeq,
        gatewayIntentId: gatewayIntentId,
        errorCode: 'VOID_NOT_ALLOWED_POST_SETTLEMENT',
        errorMessage: 'Post-settlement transactions require refund, not void',
      );
      _cacheResult(idempotencyKey, gatewayIntentId, blocked);
      return blocked;
    }

    if (record.countedInClearing) {
      _subtractFromClearing(record.tenderType, record.amountMinor);
      record.countedInClearing = false;
    }
    record
      ..state = PaymentLegState.reversed
      ..serverEventSeq = seq;
    _emitWebhook(record, PaymentLegState.reversed, seq);

    final result = GatewayPaymentResult(
      state: PaymentLegState.reversed,
      serverEventSeq: seq,
      gatewayIntentId: gatewayIntentId,
    );
    _cacheResult(idempotencyKey, gatewayIntentId, result);
    return result;
  }

  @override
  Future<GatewayPaymentResult> refundPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required int amountMinor,
    required String reasonCode,
  }) async {
    final cached = _checkIdempotency(idempotencyKey);
    if (cached != null) {
      return cached;
    }

    final record = _intentsById[gatewayIntentId];
    final seq = _nextSeq();
    if (record == null) {
      final missing = GatewayPaymentResult(
        state: PaymentLegState.failed,
        serverEventSeq: seq,
        gatewayIntentId: gatewayIntentId,
        errorCode: 'INTENT_NOT_FOUND',
        errorMessage: 'No intent found to refund for $gatewayIntentId',
      );
      _cacheResult(idempotencyKey, gatewayIntentId, missing);
      return missing;
    }

    final refundable = record.amountMinor - record.refundedMinor;
    if (amountMinor <= 0 || amountMinor > refundable) {
      final invalid = GatewayPaymentResult(
        state: record.state,
        serverEventSeq: record.serverEventSeq,
        gatewayIntentId: gatewayIntentId,
        errorCode: 'INVALID_REFUND_AMOUNT',
        errorMessage: 'Refund amount $amountMinor exceeds refundable $refundable',
      );
      _cacheResult(idempotencyKey, gatewayIntentId, invalid);
      return invalid;
    }

    record
      ..refundedMinor += amountMinor
      ..serverEventSeq = seq;
    if (record.countedInClearing) {
      _subtractFromClearing(record.tenderType, amountMinor);
    }
    if (record.refundedMinor == record.amountMinor) {
      record.state = PaymentLegState.reversed;
    }
    _emitWebhook(record, record.state, seq);

    final result = GatewayPaymentResult(
      state: record.state,
      serverEventSeq: seq,
      gatewayIntentId: gatewayIntentId,
      approvalCode: record.approvalCode,
    );
    _cacheResult(idempotencyKey, gatewayIntentId, result);
    return result;
  }

  @override
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId) async {
    final mismatch = _faultRegistry.hasEodBatchCountMismatch ? eodMismatchDeltaMinor : 0;
    return AcquirerClearingSummary(
      batchId: batchId,
      cardTotalMinor: _cardClearingMinor + mismatch,
      qrisWalletTotalMinor: _qrisWalletClearingMinor,
    );
  }

  /// Marks an intent as settled so pre-settlement voids are rejected.
  void markIntentSettled(String gatewayIntentId) {
    final record = _intentsById[gatewayIntentId];
    if (record == null) {
      return;
    }
    final seq = _nextSeq();
    record
      ..state = PaymentLegState.settled
      ..serverEventSeq = seq;
    _emitWebhook(record, PaymentLegState.settled, seq);
  }

  /// Deterministically emits a late post-expiry QRIS `PAID` webhook.
  void emitLateQrisSettlement(String gatewayIntentId) {
    final record = _intentsById[gatewayIntentId];
    if (record == null) {
      return;
    }
    final seq = _nextSeq();
    record
      ..state = PaymentLegState.paid
      ..serverEventSeq = seq;
    if (!record.countedInClearing) {
      record.countedInClearing = true;
      _addToClearing(record.tenderType, record.amountMinor);
    }
    _emitWebhook(record, PaymentLegState.paid, seq, isLatePostExpiry: true);
  }

  /// Clears all simulated state and clearing totals.
  void reset() {
    _idempotencyCache.clear();
    _intentsById.clear();
    _intentIdByKey.clear();
    _legsPerOrder.clear();
    _emittedWebhooks.clear();
    _sequence = 0;
    _intentCounter = 0;
    _duplicateRetryCount = 0;
    _cardClearingMinor = 0;
    _qrisWalletClearingMinor = 0;
  }

  /// Closes the webhook broadcast stream.
  Future<void> dispose() async {
    await _webhookController.close();
  }

  GatewayPaymentResult? _checkIdempotency(String idempotencyKey) {
    final existing = _idempotencyCache[idempotencyKey];
    if (existing != null) {
      _duplicateRetryCount += 1;
    }
    return existing;
  }

  void _storeIntent(_SandboxIntentRecord record) {
    _intentsById[record.gatewayIntentId] = record;
  }

  void _cacheResult(String idempotencyKey, String intentId, GatewayPaymentResult result) {
    _idempotencyCache[idempotencyKey] = result;
    _intentIdByKey[idempotencyKey] = intentId;
  }

  int _recordOrderLeg(String orderId) {
    final nextLeg = (_legsPerOrder[orderId] ?? 0) + 1;
    _legsPerOrder[orderId] = nextLeg;
    return nextLeg;
  }

  bool _shouldDeclineSplitLeg2(String paymentLegId, int legIndex) {
    if (!_faultRegistry.hasSplitTenderLeg2Decline) {
      return false;
    }
    final normalized = paymentLegId.toLowerCase();
    return legIndex >= 2 ||
        normalized.contains('leg2') ||
        normalized.contains('leg-2') ||
        normalized.endsWith('-2');
  }

  String _nextIntentId(TenderType tenderType) {
    _intentCounter += 1;
    return 'sbx_${tenderType.wireValue}_${_intentCounter.toString().padLeft(4, '0')}';
  }

  int _nextSeq() {
    return _sequence += 1;
  }

  String _approvalCodeFor(int seq) => 'APV${seq.toString().padLeft(6, '0')}';

  String _buildQrPayload(String intentId, int amountMinor) =>
      PanMasker.sanitize('QRIS:AEGISTILL:$intentId:$amountMinor:IDR');

  void _addToClearing(TenderType tenderType, int amountMinor) {
    switch (tenderType) {
      case TenderType.edcCard:
        _cardClearingMinor += amountMinor;
      case TenderType.qris:
      case TenderType.ewallet:
      case TenderType.loyaltyWallet:
        _qrisWalletClearingMinor += amountMinor;
      case TenderType.cash:
        break;
    }
  }

  void _subtractFromClearing(TenderType tenderType, int amountMinor) {
    switch (tenderType) {
      case TenderType.edcCard:
        _cardClearingMinor -= amountMinor;
      case TenderType.qris:
      case TenderType.ewallet:
      case TenderType.loyaltyWallet:
        _qrisWalletClearingMinor -= amountMinor;
      case TenderType.cash:
        break;
    }
  }

  void _emitWebhook(
    _SandboxIntentRecord record,
    PaymentLegState state,
    int seq, {
    bool isOutOfOrder = false,
    bool isLatePostExpiry = false,
  }) {
    final event = SandboxWebhookEvent(
      gatewayIntentId: record.gatewayIntentId,
      orderId: record.orderId,
      paymentLegId: record.paymentLegId,
      state: state,
      serverEventSeq: seq,
      timestampMs: _clock.serverSyncedMs,
      isOutOfOrder: isOutOfOrder,
      isLatePostExpiry: isLatePostExpiry,
    );
    _emittedWebhooks.add(event);
    if (!_webhookController.isClosed) {
      _webhookController.add(event);
    }
  }
}
