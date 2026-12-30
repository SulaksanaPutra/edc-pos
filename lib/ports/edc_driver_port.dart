import 'package:pos/domain/value_objects/money.dart';

enum EdcTerminalPhase {
  idle,
  waitingForCard,
  readingChip,
  authorizing,
  approved,
  declined,
  earlyChipPull,
  nfcClash,
  disconnected,
}

class EdcFrame {
  const EdcFrame({
    required this.phase,
    required this.sanitizedMessage,
    this.stan,
    this.approvalCode,
    this.maskedPan,
    this.cardTokenHash,
    this.errorCode,
  });

  final EdcTerminalPhase phase;
  final String sanitizedMessage;
  final String? stan;
  final String? approvalCode;
  final String? maskedPan;
  final String? cardTokenHash;
  final String? errorCode;
}

class EdcBatchTotals {
  const EdcBatchTotals({
    required this.batchId,
    required this.transactionCount,
    required this.totalMinor,
  });

  final String batchId;
  final int transactionCount;
  final Money totalMinor;
}

abstract interface class EdcDriverPort {
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor});
  Future<void> cancelActiveSale();
  Future<EdcBatchTotals> queryBatchTotals();
  Future<bool> checkConnection();
  Future<void> dispose();
}
