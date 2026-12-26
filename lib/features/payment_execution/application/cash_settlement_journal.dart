/// Immutable double-entry cash settlement journal with Rp 50 rounding adjustment (`#64`).
class CashSettlementJournal {
  const CashSettlementJournal({
    required this.cashDebitMinor,
    required this.grossSalesCreditMinor,
    required this.taxCreditMinor,
    required this.roundingAdjMinor,
  });

  /// `1010-CASH` debit amount (exact Rp 50 rounded cash payable).
  final int cashDebitMinor;

  /// `4010-GROSS_SALES` credit amount.
  final int grossSalesCreditMinor;

  /// `2010-TAX_PAYABLE` credit amount.
  final int taxCreditMinor;

  /// `5020-ROUNDING_ADJ` signed adjustment (`payable - exactTotal`).
  /// Positive = credit (rounding gain), negative = debit (rounding expense).
  final int roundingAdjMinor;

  int get totalDebitsMinor => cashDebitMinor + (roundingAdjMinor < 0 ? -roundingAdjMinor : 0);

  int get totalCreditsMinor =>
      grossSalesCreditMinor + taxCreditMinor + (roundingAdjMinor > 0 ? roundingAdjMinor : 0);

  bool get isBalanced => totalDebitsMinor == totalCreditsMinor;
}
