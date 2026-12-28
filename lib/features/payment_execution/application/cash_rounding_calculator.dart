import 'package:aegistill_mpos/features/payment_execution/application/cash_settlement_journal.dart';

class CashRoundingCalculator {
  const CashRoundingCalculator._();

  static const int roundingUnitMinor = 50;
  static const List<int> bankDenominationsMinor = <int>[50000, 100000, 200000];

  static int roundHalfToEvenRp50(int exactAmountMinor) {
    if (exactAmountMinor <= 0) {
      return 0;
    }
    final remainder = exactAmountMinor % roundingUnitMinor;
    if (remainder == 0) {
      return exactAmountMinor;
    }
    final lower = exactAmountMinor - remainder;
    if (remainder < 25) {
      return lower;
    }
    if (remainder > 25) {
      return lower + roundingUnitMinor;
    }
    final lowerSteps = lower ~/ roundingUnitMinor;
    return lowerSteps.isEven ? lower : lower + roundingUnitMinor;
  }

  static int roundingDeltaMinor(int exactAmountMinor) =>
      roundHalfToEvenRp50(exactAmountMinor) - exactAmountMinor;

  static int changeDueMinor({required int exactAmountMinor, required int tenderedMinor}) =>
      tenderedMinor - roundHalfToEvenRp50(exactAmountMinor);

  static bool canComplete({required int exactAmountMinor, required int tenderedMinor}) =>
      tenderedMinor >= roundHalfToEvenRp50(exactAmountMinor);

  static List<int> quickTenderAmounts(int exactAmountMinor) {
    final payable = roundHalfToEvenRp50(exactAmountMinor);
    final chips = <int>[payable];
    for (final denom in bankDenominationsMinor) {
      if (denom > payable && !chips.contains(denom)) {
        chips.add(denom);
      }
    }
    return chips;
  }

  static CashSettlementJournal buildJournal({required int grossSalesMinor, required int taxMinor}) {
    final exactTotal = grossSalesMinor + taxMinor;
    final payable = roundHalfToEvenRp50(exactTotal);
    return CashSettlementJournal(
      cashDebitMinor: payable,
      grossSalesCreditMinor: grossSalesMinor,
      taxCreditMinor: taxMinor,
      roundingAdjMinor: payable - exactTotal,
    );
  }
}
