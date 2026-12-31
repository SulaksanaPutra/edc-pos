import 'dart:math';

import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/cash_settlement_journal.dart';

final class CashRoundingCalculator {
  const CashRoundingCalculator(this.settings);

  final StoreMoneySettings settings;

  int payableMinor(int exactAmountMinor) => MoneyRounding.roundToStepHalfEven(
    Money(max(0, exactAmountMinor), settings.currency),
    settings.cashRoundingStep,
  ).minor;

  int roundingDeltaMinor(int exactAmountMinor) => payableMinor(exactAmountMinor) - exactAmountMinor;

  bool canComplete({required int exactAmountMinor, required int tenderedMinor}) =>
      tenderedMinor >= payableMinor(exactAmountMinor);

  List<int> quickTenderAmounts(int exactAmountMinor) {
    final payable = payableMinor(exactAmountMinor);
    return <int>[
      payable,
      for (final amount in settings.quickCash)
        if (amount.minor > payable) amount.minor,
    ];
  }

  CashSettlementJournal buildJournal({required int grossSalesMinor, required int taxMinor}) {
    final exactTotal = grossSalesMinor + taxMinor;
    final payable = payableMinor(exactTotal);
    return CashSettlementJournal(
      cashDebitMinor: payable,
      grossSalesCreditMinor: grossSalesMinor,
      taxCreditMinor: taxMinor,
      roundingAdjMinor: payable - exactTotal,
    );
  }
}
