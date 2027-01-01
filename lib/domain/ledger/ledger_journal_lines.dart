import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_hash_chain.dart';
import 'package:pos/domain/ledger/ledger_line_spec.dart';
import 'package:pos/domain/value_objects/money.dart';

abstract final class LedgerJournalLines {
  static List<LedgerLineSpec> capture({
    required TenderType tenderType,
    required Money amountMinor,
    AccountCode creditAccount = AccountCode.grossSales,
  }) {
    requirePositive(amountMinor, 'amountMinor');
    return <LedgerLineSpec>[
      LedgerLineSpec.debit(
        accountCode: LedgerHashChain.assetAccountForTender(tenderType),
        amountMinor: amountMinor,
        entryType: LedgerEntryType.capture,
      ),
      LedgerLineSpec.credit(
        accountCode: creditAccount,
        amountMinor: amountMinor,
        entryType: LedgerEntryType.capture,
      ),
    ];
  }

  static List<LedgerLineSpec> depositUse(Money depositMinor) {
    requireNonNegative(depositMinor, 'depositMinor');
    if (depositMinor.isZero) return const <LedgerLineSpec>[];
    return <LedgerLineSpec>[
      LedgerLineSpec.debit(
        accountCode: AccountCode.customerDeposits,
        amountMinor: depositMinor,
        entryType: LedgerEntryType.depositUse,
      ),
      LedgerLineSpec.credit(
        accountCode: AccountCode.grossSales,
        amountMinor: depositMinor,
        entryType: LedgerEntryType.depositUse,
      ),
    ];
  }

  static List<LedgerLineSpec> taxAccrual(Money taxMinor) {
    requireNonNegative(taxMinor, 'taxMinor');
    if (taxMinor.isZero) return const <LedgerLineSpec>[];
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

  static List<LedgerLineSpec> mdrExpense(Money mdrMinor) {
    requireNonNegative(mdrMinor, 'mdrMinor');
    if (mdrMinor.isZero) return const <LedgerLineSpec>[];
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

  static List<LedgerLineSpec> cashRounding(Money cashRoundingMinor, Money cashRoundingStep) {
    if (cashRoundingMinor.abs() * 2 > cashRoundingStep) {
      throw ArgumentError.value(
        cashRoundingMinor,
        'cashRoundingMinor',
        'must not exceed half of the cash rounding step $cashRoundingStep',
      );
    }
    if (cashRoundingMinor.isZero) return const <LedgerLineSpec>[];
    final absDelta = cashRoundingMinor.abs();
    final isPositive = cashRoundingMinor.isPositive;
    return <LedgerLineSpec>[
      LedgerLineSpec.debit(
        accountCode: isPositive ? AccountCode.grossSales : AccountCode.roundingAdj,
        amountMinor: absDelta,
        entryType: LedgerEntryType.cashRounding,
      ),
      LedgerLineSpec.credit(
        accountCode: isPositive ? AccountCode.roundingAdj : AccountCode.grossSales,
        amountMinor: absDelta,
        entryType: LedgerEntryType.cashRounding,
      ),
    ];
  }

  static List<LedgerLineSpec> hold(Money amountMinor) {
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

  static List<LedgerLineSpec> holdCommit(Money amountMinor) {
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

  static List<LedgerLineSpec> releaseHold(Money amountMinor) {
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
    required Money refundAmountMinor,
    required Money taxAdjustmentMinor,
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
      if (netSalesReversalMinor.isPositive)
        LedgerLineSpec.debit(
          accountCode: AccountCode.grossSales,
          amountMinor: netSalesReversalMinor,
          entryType: LedgerEntryType.refund,
        ),
      if (taxAdjustmentMinor.isPositive)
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

  static void requirePositive(Money value, String name) {
    if (!value.isPositive) {
      throw ArgumentError.value(value, name, 'must be strictly positive');
    }
  }

  static void requireNonNegative(Money value, String name) {
    if (value.isNegative) {
      throw ArgumentError.value(value, name, 'must be non-negative');
    }
  }
}
