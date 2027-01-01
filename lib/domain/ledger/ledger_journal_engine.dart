import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_hash_chain.dart';
import 'package:pos/domain/ledger/ledger_journal_lines.dart';
import 'package:pos/domain/ledger/ledger_journal_models.dart';
import 'package:pos/domain/value_objects/currency.dart';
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
    required String? paymentLegId,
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
    required Currency currency,
    String initialPreviousHash = genesisHash,
    bool verifyHashChain = true,
  }) => LedgerHashChain.verifyLedger(
    entries,
    currency: currency,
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
    AccountCode creditAccount = AccountCode.grossSales,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.capture(
      tenderType: tenderType,
      amountMinor: amountMinor,
      creditAccount: creditAccount,
    ),
  );

  LedgerBatchResult buildDepositUseBatch({
    required String journalBatchId,
    required String orderId,
    required String? paymentLegId,
    required Money depositMinor,
    required Money taxMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: <LedgerLineSpec>[
      ...LedgerJournalLines.depositUse(depositMinor),
      ...LedgerJournalLines.taxAccrual(taxMinor),
    ],
    currencyWhenEmpty: depositMinor.currency,
  );

  LedgerBatchResult buildTaxAccrualBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money taxMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.taxAccrual(taxMinor),
    currencyWhenEmpty: taxMinor.currency,
  );

  LedgerBatchResult buildMdrExpenseBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money mdrMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.mdrExpense(mdrMinor),
    currencyWhenEmpty: mdrMinor.currency,
  );

  LedgerBatchResult buildCashRoundingBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required Money cashRoundingMinor,
    required Money cashRoundingStep,
    required String previousHash,
    required int createdAtServerMs,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: LedgerJournalLines.cashRounding(cashRoundingMinor, cashRoundingStep),
    currencyWhenEmpty: cashRoundingMinor.currency,
  );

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
      lines: LedgerJournalLines.mirror(originalEntries, entryType: LedgerEntryType.voidTransaction),
    );
  }

  LedgerBatchResult buildRefundBatch({
    required String journalBatchId,
    required String orderId,
    required String? paymentLegId,
    required AccountCode sourceAccount,
    required Money refundAmountMinor,
    required Money taxAdjustmentMinor,
    required String previousHash,
    required int createdAtServerMs,
    AccountCode salesAccount = AccountCode.grossSales,
    List<LedgerEntry> roundingEntries = const <LedgerEntry>[],
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: <LedgerLineSpec>[
      ...LedgerJournalLines.refund(
        sourceAccount: sourceAccount,
        salesAccount: salesAccount,
        refundAmountMinor: refundAmountMinor,
        taxAdjustmentMinor: taxAdjustmentMinor,
      ),
      ...LedgerJournalLines.mirror(roundingEntries, entryType: LedgerEntryType.refund),
    ],
  );

  LedgerBatchResult buildCompleteSaleBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required Money captureAmountMinor,
    required Money taxMinor,
    required Money mdrMinor,
    required Money cashRoundingMinor,
    required Money cashRoundingStep,
    required String previousHash,
    required int createdAtServerMs,
    Money? depositMinor,
  }) => _commit(
    journalBatchId: journalBatchId,
    orderId: orderId,
    paymentLegId: paymentLegId,
    previousHash: previousHash,
    createdAtServerMs: createdAtServerMs,
    lines: <LedgerLineSpec>[
      ...LedgerJournalLines.capture(tenderType: tenderType, amountMinor: captureAmountMinor),
      if (depositMinor != null) ...LedgerJournalLines.depositUse(depositMinor),
      ...LedgerJournalLines.taxAccrual(taxMinor),
      ...LedgerJournalLines.mdrExpense(mdrMinor),
      ...LedgerJournalLines.cashRounding(cashRoundingMinor, cashRoundingStep),
    ],
  );

  LedgerBatchResult _commit({
    required String journalBatchId,
    required String orderId,
    required String? paymentLegId,
    required String previousHash,
    required int createdAtServerMs,
    required List<LedgerLineSpec> lines,
    Currency? currencyWhenEmpty,
  }) {
    if (lines.isEmpty && currencyWhenEmpty != null) {
      return LedgerBatchResult(
        entries: const <LedgerEntry>[],
        lastHash: previousHash,
        currency: currencyWhenEmpty,
      );
    }
    return LedgerHashChain.commitBatch(
      idFactory: _idFactory,
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: lines,
    );
  }
}
