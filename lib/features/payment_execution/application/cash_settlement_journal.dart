final class CashSettlementJournal {
  const CashSettlementJournal({
    required this.cashDebitMinor,
    required this.grossSalesCreditMinor,
    required this.taxCreditMinor,
    required this.roundingAdjMinor,
  });

  final int cashDebitMinor;

  final int grossSalesCreditMinor;

  final int taxCreditMinor;

  final int roundingAdjMinor;

  int get totalDebitsMinor => cashDebitMinor + (roundingAdjMinor < 0 ? -roundingAdjMinor : 0);

  int get totalCreditsMinor =>
      grossSalesCreditMinor + taxCreditMinor + (roundingAdjMinor > 0 ? roundingAdjMinor : 0);

  bool get isBalanced => totalDebitsMinor == totalCreditsMinor;
}
