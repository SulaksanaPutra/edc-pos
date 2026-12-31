import 'dart:async';

import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/core/utils/pan_masker.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/edc_driver_port.dart';

class SimulatedHalEdcAdapter implements EdcDriverPort {
  SimulatedHalEdcAdapter({
    required this.currency,
    FaultInjectionRegistry? faultRegistry,
    this.stepDelay = Duration.zero,
    this.batchId = 'BATCH-SIM-001',
    this.simulatedRawCard = '4811111111111114',
    this.telemetrySink,
  }) : _faultRegistry = faultRegistry ?? FaultInjectionRegistry();

  final Currency currency;
  final FaultInjectionRegistry _faultRegistry;
  final Duration stepDelay;
  final String batchId;
  final String simulatedRawCard;
  final void Function(String sanitizedLine)? telemetrySink;

  final List<String> _telemetryLog = <String>[];

  bool _disconnected = false;
  bool _cancelled = false;
  bool _nextDecline = false;
  String? _nextDeclineErrorCode;
  int _stanCounter = 0;
  int _batchTransactionCount = 0;
  late Money _batchTotalMinor = Money.zero(currency);

  List<String> get telemetryLog => List<String>.unmodifiable(_telemetryLog);

  void setDisconnected({required bool disconnected}) {
    _disconnected = disconnected;
    _log(disconnected ? 'EDC peripheral disconnected' : 'EDC peripheral connected');
  }

  void setNextSaleOutcome({required bool decline, String? errorCode}) {
    _nextDecline = decline;
    _nextDeclineErrorCode = errorCode;
  }

  void reset() {
    _disconnected = false;
    _cancelled = false;
    _nextDecline = false;
    _nextDeclineErrorCode = null;
    _stanCounter = 0;
    _batchTransactionCount = 0;
    _batchTotalMinor = Money.zero(currency);
    _telemetryLog.clear();
  }

  String recordTelemetry(String rawMessage) => _log(rawMessage);

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) async* {
    _cancelled = false;
    final sanitizedKey = PanMasker.sanitize(idempotencyKey);

    if (_disconnected) {
      yield _frame(
        phase: EdcTerminalPhase.disconnected,
        message: 'EDC peripheral disconnected for key=$sanitizedKey',
        errorCode: 'EDC_DISCONNECTED',
      );
      return;
    }

    yield _frame(
      phase: EdcTerminalPhase.waitingForCard,
      message: 'WAITING_FOR_CARD amount=$amountMinor key=$sanitizedKey',
    );
    await _pause();

    if (_cancelled) {
      yield _frame(
        phase: EdcTerminalPhase.declined,
        message: 'Sale cancelled during WAITING_FOR_CARD key=$sanitizedKey',
        errorCode: 'CANCELLED',
      );
      return;
    }

    if (_faultRegistry.hasMultiCardNfcClash) {
      yield _frame(
        phase: EdcTerminalPhase.nfcClash,
        message: 'NFC_COLLISION_MULTI_CARD: Multiple contactless cards detected.',
        errorCode: 'NFC_COLLISION_MULTI_CARD',
      );
      return;
    }

    yield _frame(
      phase: EdcTerminalPhase.readingChip,
      message: 'READING_CHIP key=$sanitizedKey card=$simulatedRawCard',
    );
    await _pause();

    if (_cancelled) {
      yield _frame(
        phase: EdcTerminalPhase.declined,
        message: 'Sale cancelled during READING_CHIP key=$sanitizedKey',
        errorCode: 'CANCELLED',
      );
      return;
    }

    if (_faultRegistry.hasEarlyChipPull) {
      yield _frame(
        phase: EdcTerminalPhase.earlyChipPull,
        message: 'EMV_EARLY_CARD_REMOVAL: Chip card removed before read completed.',
        errorCode: 'EMV_EARLY_CARD_REMOVAL',
      );
      return;
    }

    yield _frame(
      phase: EdcTerminalPhase.authorizing,
      message: 'AUTHORIZING amount=$amountMinor key=$sanitizedKey',
    );
    await _pause();

    if (_cancelled) {
      yield _frame(
        phase: EdcTerminalPhase.declined,
        message: 'Sale cancelled during AUTHORIZING key=$sanitizedKey',
        errorCode: 'CANCELLED',
      );
      return;
    }

    if (_faultRegistry.hasKillAppBeforeEdcAck) {
      yield _frame(
        phase: EdcTerminalPhase.disconnected,
        message: 'HARD_CRASH_BEFORE_ACK simulated for key=$sanitizedKey',
        errorCode: 'HARD_CRASH_BEFORE_ACK',
      );
      return;
    }

    final maskedCard = PanMasker.mask(simulatedRawCard);
    final tokenHash = _buildCardTokenHash(maskedCard);

    if (_nextDecline || !amountMinor.isPositive) {
      final errorCode = _nextDeclineErrorCode ?? 'ISSUER_DECLINED';
      _nextDecline = false;
      _nextDeclineErrorCode = null;
      yield _frame(
        phase: EdcTerminalPhase.declined,
        message: 'DECLINED ($errorCode) card=$maskedCard key=$sanitizedKey',
        maskedPan: maskedCard,
        cardTokenHash: tokenHash,
        errorCode: errorCode,
      );
      return;
    }

    _stanCounter += 1;
    _batchTransactionCount += 1;
    _batchTotalMinor += amountMinor;
    final stan = _stanCounter.toString().padLeft(6, '0');
    final approvalCode = 'apx-$stan';

    yield _frame(
      phase: EdcTerminalPhase.approved,
      message:
          'APPROVED stan=$stan auth=$approvalCode card=$maskedCard '
          'amount=$amountMinor key=$sanitizedKey',
      stan: stan,
      approvalCode: approvalCode,
      maskedPan: maskedCard,
      cardTokenHash: tokenHash,
    );
  }

  @override
  Future<void> cancelActiveSale() async {
    _cancelled = true;
    _log('Active EDC sale cancellation requested');
  }

  @override
  Future<EdcBatchTotals> queryBatchTotals() async {
    final mismatchOffset = _faultRegistry.hasEodBatchCountMismatch ? 1 : 0;
    final totals = EdcBatchTotals(
      batchId: batchId,
      transactionCount: _batchTransactionCount + mismatchOffset,
      totalMinor: _batchTotalMinor,
    );
    _log(
      'Batch totals queried id=${totals.batchId} '
      'count=${totals.transactionCount} totalMinor=${totals.totalMinor}',
    );
    return totals;
  }

  @override
  Future<bool> checkConnection() async {
    final connected = !_disconnected;
    _log('EDC connection check connected=$connected');
    return connected;
  }

  EdcFrame _frame({
    required EdcTerminalPhase phase,
    required String message,
    String? stan,
    String? approvalCode,
    String? maskedPan,
    String? cardTokenHash,
    String? errorCode,
  }) {
    final sanitized = _log(message);
    return EdcFrame(
      phase: phase,
      sanitizedMessage: sanitized,
      stan: stan,
      approvalCode: approvalCode,
      maskedPan: maskedPan,
      cardTokenHash: cardTokenHash,
      errorCode: errorCode,
    );
  }

  String _log(String raw) {
    final sanitized = PanMasker.sanitize(raw);
    _telemetryLog.add(sanitized);
    telemetrySink?.call(sanitized);
    return sanitized;
  }

  String _buildCardTokenHash(String maskedCard) {
    final digits = maskedCard.replaceAll(RegExp(r'\D'), '');
    return 'tok_sim_${digits.hashCode.abs().toRadixString(16)}';
  }

  Future<void> _pause() async {
    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(stepDelay);
    }
  }

  @override
  Future<void> dispose() async {
    _cancelled = true;
  }
}
