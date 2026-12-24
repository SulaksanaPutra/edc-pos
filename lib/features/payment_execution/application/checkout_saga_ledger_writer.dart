import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_batch_result.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_journal_engine.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:uuid/uuid.dart';

/// Writes balanced double-entry journal batches to SQLCipher WAL for
/// `CheckoutSagaBloc` (`#45`), preserving `SUM(DR) == SUM(CR)` and hash chaining.
final class CheckoutSagaLedgerWriter {
  CheckoutSagaLedgerWriter({
    required WalRepositoryPort walRepository,
    LedgerJournalEngine engine = const LedgerJournalEngine(),
    Uuid uuid = const Uuid(),
  }) : _walRepository = walRepository,
       _engine = engine,
       _uuid = uuid;

  final WalRepositoryPort _walRepository;
  final LedgerJournalEngine _engine;
  final Uuid _uuid;

  Future<LedgerBatchResult> recordHoldReserve({
    required Order order,
    required PaymentLeg leg,
    required String previousHash,
    required int createdAtServerMs,
  }) async {
    final batch = _engine.buildHoldBatch(
      journalBatchId: _uuid.v7(),
      orderId: order.id,
      paymentLegId: leg.id,
      amountMinor: leg.amountMinor,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
    );
    await _walRepository.appendLedgerBatch(batch.entries);
    return batch;
  }

  Future<LedgerBatchResult> recordHoldCommit({
    required Order order,
    required PaymentLeg leg,
    required int taxMinor,
    required int mdrMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) async {
    final entries = <LedgerEntry>[];
    var hash = previousHash;

    final commitBatch = _engine.buildHoldCommitBatch(
      journalBatchId: _uuid.v7(),
      orderId: order.id,
      paymentLegId: leg.id,
      amountMinor: leg.amountMinor,
      previousHash: hash,
      createdAtServerMs: createdAtServerMs,
    );
    entries.addAll(commitBatch.entries);
    hash = commitBatch.lastHash;

    if (taxMinor > 0) {
      final taxBatch = _engine.buildTaxAccrualBatch(
        journalBatchId: _uuid.v7(),
        orderId: order.id,
        paymentLegId: leg.id,
        taxMinor: taxMinor,
        previousHash: hash,
        createdAtServerMs: createdAtServerMs,
      );
      entries.addAll(taxBatch.entries);
      hash = taxBatch.lastHash;
    }

    if (mdrMinor > 0) {
      final mdrBatch = _engine.buildMdrExpenseBatch(
        journalBatchId: _uuid.v7(),
        orderId: order.id,
        paymentLegId: leg.id,
        mdrMinor: mdrMinor,
        previousHash: hash,
        createdAtServerMs: createdAtServerMs,
      );
      entries.addAll(mdrBatch.entries);
      hash = mdrBatch.lastHash;
    }

    if (entries.isNotEmpty) {
      await _walRepository.appendLedgerBatch(entries);
    }
    return LedgerBatchResult(entries: List<LedgerEntry>.unmodifiable(entries), lastHash: hash);
  }

  Future<LedgerBatchResult> recordCapture({
    required Order order,
    required PaymentLeg leg,
    required int taxMinor,
    required int mdrMinor,
    required int cashRoundingMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) async {
    final batch = _engine.buildCompleteSaleBatch(
      journalBatchId: _uuid.v7(),
      orderId: order.id,
      paymentLegId: leg.id,
      tenderType: leg.tenderType,
      captureAmountMinor: leg.amountMinor,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      taxMinor: taxMinor,
      mdrMinor: mdrMinor,
      cashRoundingMinor: cashRoundingMinor,
    );
    await _walRepository.appendLedgerBatch(batch.entries);
    return batch;
  }
}
