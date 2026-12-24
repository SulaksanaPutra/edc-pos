import 'package:aegistill_mpos/features/payment_execution/application/cash_settlement_journal.dart';

/// Pure integer-IDR Rp 50 half-to-even rounding and change calculator (`#64`).
class CashRoundingCalculator {
  const CashRoundingCalculator._();

  static const int roundingUnitMinor = 50;
  static const List<int> bankDenominationsMinor = <int>[50000, 100000, 200000];

  /// Rounds [exactAmountMinor] to the nearest Rp 50 using banker's half-to-even rule.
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

  /// Signed rounding delta (`payable - exact`).
  static int roundingDeltaMinor(int exactAmountMinor) =>
      roundHalfToEvenRp50(exactAmountMinor) - exactAmountMinor;

  /// Change due to customer (`tendered - roundedPayable`).
  static int changeDueMinor({required int exactAmountMinor, required int tenderedMinor}) =>
      tenderedMinor - roundHalfToEvenRp50(exactAmountMinor);

  /// Whether [tenderedMinor] covers the rounded cash payable.
  static bool canComplete({required int exactAmountMinor, required int tenderedMinor}) =>
      tenderedMinor >= roundHalfToEvenRp50(exactAmountMinor);

  /// Returns exact payable plus relevant bank denomination quick-tender chips.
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

  /// Builds balanced 4-account double-entry WAL journal lines (`1010`, `4010`, `2010`, `5020`).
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
