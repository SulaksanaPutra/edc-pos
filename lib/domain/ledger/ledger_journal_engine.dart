import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/idr_rounding.dart';
import 'package:aegistill_mpos/domain/financial/pos_invariants.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_journal_models.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';

/// Pure-Dart double-entry ledger journal engine operating on the canonical
/// 8-account Chart of Accounts with deterministic SHA-256 hash chaining
/// (`docs/domain-model.md` Section 3.2, ADR-0003).
final class LedgerJournalEngine {
  const LedgerJournalEngine({LedgerEntryIdFactory? idFactory})
    : _idFactory = idFactory ?? defaultIdFactory;

  /// Canonical 64-zero genesis hash anchoring the first entry in a ledger chain.
  static const String genesisHash =
      '0000000000000000000000000000000000000000000000000000000000000000';

  final LedgerEntryIdFactory _idFactory;

  static String defaultIdFactory({required String journalBatchId, required int lineIndex}) {
    return '$journalBatchId-$lineIndex';
  }

  /// Resolves the canonical asset account for a [tenderType].
  static AccountCode assetAccountForTender(TenderType tenderType) {
    return switch (tenderType) {
      TenderType.cash => AccountCode.cash,
      TenderType.edcCard ||
      TenderType.qris ||
      TenderType.ewallet ||
      TenderType.loyaltyWallet => AccountCode.merchantClearing,
    };
  }

  /// Allocates [totalTaxMinor] proportionally across [legAmountsMinor] using
  /// the Hare-Niemeyer largest-remainder method so `SUM(parts) == totalTaxMinor`.
  static List<int> allocateProRataTax({
    required int totalTaxMinor,
    required List<int> legAmountsMinor,
  }) {
    if (totalTaxMinor < 0) {
      throw ArgumentError.value(totalTaxMinor, 'totalTaxMinor', 'must be non-negative');
    }
    if (totalTaxMinor == 0) {
      return List<int>.unmodifiable(List<int>.filled(legAmountsMinor.length, 0));
    }
    return IdrRounding.allocateByWeights(totalTaxMinor, legAmountsMinor);
  }

  /// Computes the deterministic SHA-256 digest over [previousHash] and
  /// length-prefixed canonical ordered [LedgerEntry] fields.
  static String computeEntryHash({
    required String previousHash,
    required String id,
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required AccountCode accountCode,
    required int debitMinor,
    required int creditMinor,
    required LedgerEntryType entryType,
    required int createdAtServerMs,
  }) {
    final fields = <String>[
      previousHash,
      id,
      journalBatchId,
      orderId,
      paymentLegId,
      accountCode.code,
      debitMinor.toString(),
      creditMinor.toString(),
      entryType.wireValue,
      createdAtServerMs.toString(),
    ];
    final canonical = fields.map((String field) => '${field.length}:$field').join('|');
    return Sha256Hasher.digestHex(canonical);
  }

  /// Verifies zero-sum conservation (`SUM(debit) == SUM(credit)`) and
  /// single-sided entry invariants across [entries], plus optional SHA-256
  /// hash-chain integrity starting from [initialPreviousHash].
  static LedgerVerificationResult verifyLedger(
    List<LedgerEntry> entries, {
    String initialPreviousHash = genesisHash,
    bool verifyHashChain = true,
  }) {
    var totalDebit = 0;
    var totalCredit = 0;
    var expectedPrevHash = initialPreviousHash;
    final errors = <String>[];

    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isDebitOnly = entry.debitMinor > 0 && entry.creditMinor == 0;
      final isCreditOnly = entry.creditMinor > 0 && entry.debitMinor == 0;
      if (!isDebitOnly && !isCreditOnly) {
        errors.add('Entry ${entry.id} at index $i violates single-sided DR/CR invariant');
      }
      totalDebit += entry.debitMinor;
      totalCredit += entry.creditMinor;

      if (verifyHashChain) {
        final expectedHash = computeEntryHash(
          previousHash: expectedPrevHash,
          id: entry.id,
          journalBatchId: entry.journalBatchId,
          orderId: entry.orderId,
          paymentLegId: entry.paymentLegId,
          accountCode: entry.accountCode,
          debitMinor: entry.debitMinor,
          creditMinor: entry.creditMinor,
          entryType: entry.entryType,
          createdAtServerMs: entry.createdAtServerMs,
        );
        if (entry.entryHash != expectedHash) {
          errors.add('Hash mismatch at index $i (entry ${entry.id})');
        }
        expectedPrevHash = entry.entryHash;
      }
    }

    if (totalDebit != totalCredit) {
      errors.add(
        'Zero-sum conservation violated: totalDebit=$totalDebit != totalCredit=$totalCredit',
      );
    }

    return LedgerVerificationResult(
      isValid: errors.isEmpty,
      totalDebitMinor: totalDebit,
      totalCreditMinor: totalCredit,
      entryCount: entries.length,
      errors: errors,
    );
  }

  /// Posts a balanced capture batch (`DR 1010-CASH` or `DR 1020-MERCHANT_CLEARING`,
  /// `CR 4010-GROSS_SALES`).
  LedgerBatchResult buildCaptureBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required int amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    _requirePositive(amountMinor, 'amountMinor');
    final assetAccount = assetAccountForTender(tenderType);
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: <LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: assetAccount,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.capture,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.grossSales,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.capture,
        ),
      ],
    );
  }

  /// Posts PPN 11% tax accrual (`DR 4010-GROSS_SALES`, `CR 2010-TAX_PAYABLE`).
  /// Returns an empty batch when [taxMinor] is 0.
  LedgerBatchResult buildTaxAccrualBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required int taxMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    _requireNonNegative(taxMinor, 'taxMinor');
    if (taxMinor == 0) {
      return LedgerBatchResult(entries: const <LedgerEntry>[], lastHash: previousHash);
    }
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: <LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: AccountCode.grossSales,
          amountMinor: taxMinor,
          entryType: LedgerEntryType.taxAccrual,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.taxPayable,
          amountMinor: taxMinor,
          entryType: LedgerEntryType.taxAccrual,
        ),
      ],
    );
  }

  /// Posts internal MDR merchant expense (`DR 5010-MDR_EXPENSE`,
  /// `CR 1020-MERCHANT_CLEARING`). Returns an empty batch when [mdrMinor] is 0.
  LedgerBatchResult buildMdrExpenseBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required int mdrMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    _requireNonNegative(mdrMinor, 'mdrMinor');
    if (mdrMinor == 0) {
      return LedgerBatchResult(entries: const <LedgerEntry>[], lastHash: previousHash);
    }
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: <LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: AccountCode.mdrExpense,
          amountMinor: mdrMinor,
          entryType: LedgerEntryType.mdrExpense,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.merchantClearing,
          amountMinor: mdrMinor,
          entryType: LedgerEntryType.mdrExpense,
        ),
      ],
    );
  }

  /// Posts signed Rp 50 cash rounding adjustment in `[-25, +25]`.
  LedgerBatchResult buildCashRoundingBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required int cashRoundingMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    if (cashRoundingMinor.abs() > PosInvariants.maxCashRoundingAbsMinor) {
      throw ArgumentError.value(
        cashRoundingMinor,
        'cashRoundingMinor',
        'must be within [-${PosInvariants.maxCashRoundingAbsMinor}, +${PosInvariants.maxCashRoundingAbsMinor}]',
      );
    }
    if (cashRoundingMinor == 0) {
      return LedgerBatchResult(entries: const <LedgerEntry>[], lastHash: previousHash);
    }
    final absDelta = cashRoundingMinor.abs();
    final isPositive = cashRoundingMinor > 0;
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: <LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: isPositive ? AccountCode.cash : AccountCode.roundingAdj,
          amountMinor: absDelta,
          entryType: LedgerEntryType.cashRounding,
        ),
        LedgerLineSpec.credit(
          accountCode: isPositive ? AccountCode.roundingAdj : AccountCode.cash,
          amountMinor: absDelta,
          entryType: LedgerEntryType.cashRounding,
        ),
      ],
    );
  }

  /// Posts volatile split-leg hold reserve (`DR 1030-WALLET_ESCROW`,
  /// `CR 2020-UNSETTLED_HOLD`).
  LedgerBatchResult buildHoldBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required int amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    _requirePositive(amountMinor, 'amountMinor');
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: <LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: AccountCode.walletEscrow,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.hold,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.unsettledHold,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.hold,
        ),
      ],
    );
  }

  /// Commits a held volatile split-leg upon final leg capture
  /// (`DR 2020-UNSETTLED_HOLD`, `CR 4010-GROSS_SALES`).
  LedgerBatchResult buildHoldCommitBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required int amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    _requirePositive(amountMinor, 'amountMinor');
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: <LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: AccountCode.unsettledHold,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.capture,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.grossSales,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.capture,
        ),
      ],
    );
  }

  /// Releases a held volatile split-leg during compensation rollback
  /// (`DR 2020-UNSETTLED_HOLD`, `CR 1030-WALLET_ESCROW`).
  LedgerBatchResult buildReleaseHoldBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required int amountMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    _requirePositive(amountMinor, 'amountMinor');
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: <LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: AccountCode.unsettledHold,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.releaseHold,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.walletEscrow,
          amountMinor: amountMinor,
          entryType: LedgerEntryType.releaseHold,
        ),
      ],
    );
  }

  /// Generates an exact DR/CR mirror reversal batch for a pre-settlement Void.
  LedgerBatchResult buildVoidMirrorBatch({
    required String journalBatchId,
    required List<LedgerEntry> originalEntries,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    if (originalEntries.isEmpty) {
      throw ArgumentError.value(originalEntries, 'originalEntries', 'must not be empty');
    }
    final mirrorLines = <LedgerLineSpec>[
      for (final entry in originalEntries)
        LedgerLineSpec(
          accountCode: entry.accountCode,
          debitMinor: entry.creditMinor,
          creditMinor: entry.debitMinor,
          entryType: LedgerEntryType.voidTransaction,
          orderId: entry.orderId,
          paymentLegId: entry.paymentLegId,
        ),
    ];
    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: originalEntries.first.orderId,
      paymentLegId: originalEntries.first.paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: mirrorLines,
    );
  }

  /// Posts a post-settlement partial or full Refund with optional pro-rata tax
  /// adjustment (`DR 4010-GROSS_SALES` + `DR 2010-TAX_PAYABLE`,
  /// `CR 1010-CASH` or `CR 1020-MERCHANT_CLEARING`).
  LedgerBatchResult buildRefundBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required int refundAmountMinor,
    required int taxAdjustmentMinor,
    required String previousHash,
    required int createdAtServerMs,
  }) {
    _requirePositive(refundAmountMinor, 'refundAmountMinor');
    _requireNonNegative(taxAdjustmentMinor, 'taxAdjustmentMinor');
    if (taxAdjustmentMinor > refundAmountMinor) {
      throw ArgumentError.value(
        taxAdjustmentMinor,
        'taxAdjustmentMinor',
        'must not exceed refundAmountMinor',
      );
    }

    final assetAccount = assetAccountForTender(tenderType);
    final netSalesReversalMinor = refundAmountMinor - taxAdjustmentMinor;
    final lines = <LedgerLineSpec>[
      if (netSalesReversalMinor > 0)
        LedgerLineSpec.debit(
          accountCode: AccountCode.grossSales,
          amountMinor: netSalesReversalMinor,
          entryType: LedgerEntryType.refund,
        ),
      if (taxAdjustmentMinor > 0)
        LedgerLineSpec.debit(
          accountCode: AccountCode.taxPayable,
          amountMinor: taxAdjustmentMinor,
          entryType: LedgerEntryType.refund,
        ),
      LedgerLineSpec.credit(
        accountCode: assetAccount,
        amountMinor: refundAmountMinor,
        entryType: LedgerEntryType.refund,
      ),
    ];

    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: lines,
    );
  }

  /// Posts capture, optional tax accrual, optional MDR expense, and optional
  /// cash rounding inside a single balanced `journalBatchId`.
  LedgerBatchResult buildCompleteSaleBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required TenderType tenderType,
    required int captureAmountMinor,
    required String previousHash,
    required int createdAtServerMs,
    int taxMinor = 0,
    int mdrMinor = 0,
    int cashRoundingMinor = 0,
  }) {
    _requirePositive(captureAmountMinor, 'captureAmountMinor');
    _requireNonNegative(taxMinor, 'taxMinor');
    _requireNonNegative(mdrMinor, 'mdrMinor');
    if (cashRoundingMinor.abs() > PosInvariants.maxCashRoundingAbsMinor) {
      throw ArgumentError.value(
        cashRoundingMinor,
        'cashRoundingMinor',
        'must be within [-${PosInvariants.maxCashRoundingAbsMinor}, +${PosInvariants.maxCashRoundingAbsMinor}]',
      );
    }

    final assetAccount = assetAccountForTender(tenderType);
    final lines = <LedgerLineSpec>[
      LedgerLineSpec.debit(
        accountCode: assetAccount,
        amountMinor: captureAmountMinor,
        entryType: LedgerEntryType.capture,
      ),
      LedgerLineSpec.credit(
        accountCode: AccountCode.grossSales,
        amountMinor: captureAmountMinor,
        entryType: LedgerEntryType.capture,
      ),
      if (taxMinor > 0) ...<LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: AccountCode.grossSales,
          amountMinor: taxMinor,
          entryType: LedgerEntryType.taxAccrual,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.taxPayable,
          amountMinor: taxMinor,
          entryType: LedgerEntryType.taxAccrual,
        ),
      ],
      if (mdrMinor > 0) ...<LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: AccountCode.mdrExpense,
          amountMinor: mdrMinor,
          entryType: LedgerEntryType.mdrExpense,
        ),
        LedgerLineSpec.credit(
          accountCode: AccountCode.merchantClearing,
          amountMinor: mdrMinor,
          entryType: LedgerEntryType.mdrExpense,
        ),
      ],
      if (cashRoundingMinor != 0) ...<LedgerLineSpec>[
        LedgerLineSpec.debit(
          accountCode: cashRoundingMinor > 0 ? AccountCode.cash : AccountCode.roundingAdj,
          amountMinor: cashRoundingMinor.abs(),
          entryType: LedgerEntryType.cashRounding,
        ),
        LedgerLineSpec.credit(
          accountCode: cashRoundingMinor > 0 ? AccountCode.roundingAdj : AccountCode.cash,
          amountMinor: cashRoundingMinor.abs(),
          entryType: LedgerEntryType.cashRounding,
        ),
      ],
    ];

    return _commitBatch(
      journalBatchId: journalBatchId,
      orderId: orderId,
      paymentLegId: paymentLegId,
      previousHash: previousHash,
      createdAtServerMs: createdAtServerMs,
      lines: lines,
    );
  }

  LedgerBatchResult _commitBatch({
    required String journalBatchId,
    required String orderId,
    required String paymentLegId,
    required String previousHash,
    required int createdAtServerMs,
    required List<LedgerLineSpec> lines,
  }) {
    if (lines.isEmpty) {
      throw ArgumentError.value(lines, 'lines', 'journal batch must contain at least one line');
    }

    var totalDebit = 0;
    var totalCredit = 0;
    var currentHash = previousHash;
    final entries = <LedgerEntry>[];

    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final isDebitOnly = line.debitMinor > 0 && line.creditMinor == 0;
      final isCreditOnly = line.creditMinor > 0 && line.debitMinor == 0;
      if (!isDebitOnly && !isCreditOnly) {
        throw ArgumentError.value(
          line,
          'lines[$i]',
          'each ledger line must be strictly single-sided (debitMinor > 0 XOR creditMinor > 0)',
        );
      }

      totalDebit += line.debitMinor;
      totalCredit += line.creditMinor;

      final entryId = _idFactory(journalBatchId: journalBatchId, lineIndex: i);
      final resolvedOrderId = line.orderId ?? orderId;
      final resolvedLegId = line.paymentLegId ?? paymentLegId;
      final entryHash = computeEntryHash(
        previousHash: currentHash,
        id: entryId,
        journalBatchId: journalBatchId,
        orderId: resolvedOrderId,
        paymentLegId: resolvedLegId,
        accountCode: line.accountCode,
        debitMinor: line.debitMinor,
        creditMinor: line.creditMinor,
        entryType: line.entryType,
        createdAtServerMs: createdAtServerMs,
      );

      entries.add(
        LedgerEntry(
          id: entryId,
          journalBatchId: journalBatchId,
          orderId: resolvedOrderId,
          paymentLegId: resolvedLegId,
          accountCode: line.accountCode,
          debitMinor: line.debitMinor,
          creditMinor: line.creditMinor,
          entryType: line.entryType,
          entryHash: entryHash,
          createdAtServerMs: createdAtServerMs,
        ),
      );
      currentHash = entryHash;
    }

    if (totalDebit != totalCredit) {
      throw StateError(
        'Unbalanced ledger batch $journalBatchId: '
        'totalDebit=$totalDebit != totalCredit=$totalCredit',
      );
    }

    return LedgerBatchResult(entries: entries, lastHash: currentHash);
  }

  static void _requirePositive(int value, String name) {
    if (value <= 0) {
      throw ArgumentError.value(value, name, 'must be strictly positive');
    }
  }

  static void _requireNonNegative(int value, String name) {
    if (value < 0) {
      throw ArgumentError.value(value, name, 'must be non-negative');
    }
  }
}
