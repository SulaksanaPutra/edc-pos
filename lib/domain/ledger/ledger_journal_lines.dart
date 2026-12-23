import 'package:aegistill_mpos/core/constants/pos_invariants.dart';
import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_hash_chain.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_line_spec.dart';

/// Pure line-item builders for canonical double-entry journal operations.
final class LedgerJournalLines {
  const LedgerJournalLines._();

  static List<LedgerLineSpec> capture({required TenderType tenderType, required int amountMinor}) {
    requirePositive(amountMinor, 'amountMinor');
    return <LedgerLineSpec>[
      LedgerLineSpec.debit(
        accountCode: LedgerHashChain.assetAccountForTender(tenderType),
        amountMinor: amountMinor,
        entryType: LedgerEntryType.capture,
      ),
      LedgerLineSpec.credit(
        accountCode: AccountCode.grossSales,
        amountMinor: amountMinor,
        entryType: LedgerEntryType.capture,
      ),
    ];
  }

  static List<LedgerLineSpec> taxAccrual(int taxMinor) {
    requireNonNegative(taxMinor, 'taxMinor');
    if (taxMinor == 0) return const <LedgerLineSpec>[];
    return <LedgerLineSpec>[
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
    ];
  }

  static List<LedgerLineSpec> mdrExpense(int mdrMinor) {
    requireNonNegative(mdrMinor, 'mdrMinor');
    if (mdrMinor == 0) return const <LedgerLineSpec>[];
    return <LedgerLineSpec>[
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
    ];
  }

  static List<LedgerLineSpec> cashRounding(int cashRoundingMinor) {
    if (cashRoundingMinor.abs() > PosInvariants.maxCashRoundingAbsMinor) {
      throw ArgumentError.value(
        cashRoundingMinor,
        'cashRoundingMinor',
        'must be within [-${PosInvariants.maxCashRoundingAbsMinor}, +${PosInvariants.maxCashRoundingAbsMinor}]',
      );
    }
    if (cashRoundingMinor == 0) return const <LedgerLineSpec>[];
    final absDelta = cashRoundingMinor.abs();
    final isPositive = cashRoundingMinor > 0;
    return <LedgerLineSpec>[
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
    ];
  }

  static List<LedgerLineSpec> hold(int amountMinor) {
    requirePositive(amountMinor, 'amountMinor');
    return <LedgerLineSpec>[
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
    ];
  }

  static List<LedgerLineSpec> holdCommit(int amountMinor) {
    requirePositive(amountMinor, 'amountMinor');
    return <LedgerLineSpec>[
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
    ];
  }

  static List<LedgerLineSpec> releaseHold(int amountMinor) {
    requirePositive(amountMinor, 'amountMinor');
    return <LedgerLineSpec>[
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
    ];
  }

  static List<LedgerLineSpec> voidMirror(List<LedgerEntry> originalEntries) {
    if (originalEntries.isEmpty) {
      throw ArgumentError.value(originalEntries, 'originalEntries', 'must not be empty');
    }
    return <LedgerLineSpec>[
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
  }

  static List<LedgerLineSpec> refund({
    required TenderType tenderType,
    required int refundAmountMinor,
    required int taxAdjustmentMinor,
  }) {
    requirePositive(refundAmountMinor, 'refundAmountMinor');
    requireNonNegative(taxAdjustmentMinor, 'taxAdjustmentMinor');
    if (taxAdjustmentMinor > refundAmountMinor) {
      throw ArgumentError.value(
        taxAdjustmentMinor,
        'taxAdjustmentMinor',
        'must not exceed refundAmountMinor',
      );
    }
    final netSalesReversalMinor = refundAmountMinor - taxAdjustmentMinor;
    return <LedgerLineSpec>[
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
        accountCode: LedgerHashChain.assetAccountForTender(tenderType),
        amountMinor: refundAmountMinor,
        entryType: LedgerEntryType.refund,
      ),
    ];
  }

  static void requirePositive(int value, String name) {
    if (value <= 0) {
      throw ArgumentError.value(value, name, 'must be strictly positive');
    }
  }

  static void requireNonNegative(int value, String name) {
    if (value < 0) {
      throw ArgumentError.value(value, name, 'must be non-negative');
    }
  }
}
