import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_hash_chain.dart';
import 'package:pos/domain/ledger/ledger_journal_lines.dart';
import 'package:pos/domain/ledger/ledger_journal_models.dart';
import 'package:pos/domain/value_objects/money.dart';

final class LedgerJournalEngine {
  const LedgerJournalEngine({LedgerEntryIdFactory? idFactory})
    : _idFactory = idFactory ?? defaultIdFactory;

  static const String genesisHash = LedgerHashChain.genesisHash;

  final LedgerEntryIdFactory _idFactory;

  static String defaultIdFactory({required String journalBatchId, required int lineIndex}) {
    return '$journalBatchId-$lineIndex';
  }

  static AccountCode assetAccountForTender(TenderType tenderType) =>
      LedgerHashChain.assetAccountForTender(tenderType);

  static List<Money> allocateProRataTax({
    required Money totalTaxMinor,
    required List<Money> legAmountsMinor,
  }) => LedgerHashChain.allocateProRataTax(
    totalTaxMinor: totalTaxMinor,
    legAmountsMinor: legAmountsMinor,
  );

  static String computeEntryHash({
    required String previousHash,
    required String id,
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required AccountCode accountCode,
    required Money debitMinor,
    required Money creditMinor,
    required LedgerEntryType entryType,
    required int createdAtServerMs,
  }) => LedgerHashChain.computeEntryHash(
    previousHash: previousHash,
    id: id,
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    accountCode: accountCode,
    debitMinor: debitMinor,
    creditMinor: creditMinor,
    entryType: entryType,
    createdAtServerMs: createdAtServerMs,
  );

  static LedgerVerificationResult verifyLedger(
    List<LedgerEntry> entries, {
    String initialPreviousHash = genesisHash,
    bool verifyHashChain = true,
  }) => LedgerHashChain.verifyLedger(
    entries,
    initialPreviousHash: initialPreviousHash,
    verifyHashChain: verifyHashChain,
  );

  LedgerBatchResult buildCaptureBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required Money amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.capture(tenderType: tenderType, amountMinor: amountMinor),
  );

  LedgerBatchResult buildTaxAccrualBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money taxMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    final lines = LedgerJournalLines.taxAccrual(taxMinor);
    if (lines.isEmpty) {
      return LedgerBatchResult(entries: const <LedgerEntry>[], lastHash: previousHash);
    }
    return _commit(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: lines,
    );
  }

  LedgerBatchResult buildMdrExpenseBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money mdrMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    final lines = LedgerJournalLines.mdrExpense(mdrMinor);
    if (lines.isEmpty) {
      return LedgerBatchResult(entries: const <LedgerEntry>[], lastHash: previousHash);
    }
    return _commit(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: lines,
    );
  }

  LedgerBatchResult buildCashRoundingBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money cashRoundingMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    final lines = LedgerJournalLines.cashRounding(cashRoundingMinor);
    if (lines.isEmpty) {
      return LedgerBatchResult(entries: const <LedgerEntry>[], lastHash: previousHash);
    }
    return _commit(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: lines,
    );
  }

  LedgerBatchResult buildHoldBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.hold(amountMinor),
  );

  LedgerBatchResult buildHoldCommitBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.holdCommit(amountMinor),
  );

  LedgerBatchResult buildReleaseHoldBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.releaseHold(amountMinor),
  );

  LedgerBatchResult buildVoidMirrorBatch({
    required String journalBatchId,
    required List<LedgerEntry> originalEntries,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    if (originalEntries.isEmpty) {
      throw ArgumentError.value(
        originalEntries,
        'originalEntries',
        'Void mirror batch requires at least one original ledger entry.',
      );
    }
    return _commit(
      journalBatchId: journalBatchId,
      orderId: originalEntries.first.orderId,
      paymentLegId: originalEntries.first.paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: LedgerJournalLines.voidMirror(originalEntries),
    );
  }

  LedgerBatchResult buildRefundBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required Money refundAmountMinor,
    required Money taxAdjustmentMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.refund(
      tenderType: tenderType,
      refundAmountMinor: refundAmountMinor,
      taxAdjustmentMinor: taxAdjustmentMinor,
    ),
  );

  LedgerBatchResult buildCompleteSaleBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required Money captureAmountMinor,
    required String previousHash,
    required int createdAtServerMs,
    Money taxMinor = Money.zero,
    Money mdrMinor = Money.zero,
    Money cashRoundingMinor = Money.zero,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: <LedgerLineSpec>[
      ...LedgerJournalLines.capture(tenderType: tenderType, amountMinor: captureAmountMinor),
      ...LedgerJournalLines.taxAccrual(taxMinor),
      ...LedgerJournalLines.mdrExpense(mdrMinor),
      ...LedgerJournalLines.cashRounding(cashRoundingMinor),
    ],
  );

  LedgerBatchResult _commit({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required String previousHash,
    required int createdAtServerMs,
    required List<LedgerLineSpec> lines,
  }) => LedgerHashChain.commitBatch(
    idFactory: _idFactory,
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: lines,
  );
}
