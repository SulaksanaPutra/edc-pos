enum AccountCode {
  cash('1010-CASH'),
  merchantClearing('1020-MERCHANT_CLEARING'),
  walletEscrow('1030-WALLET_ESCROW'),
  taxPayable('2010-TAX_PAYABLE'),
  unsettledHold('2020-UNSETTLED_HOLD'),
  grossSales('4010-GROSS_SALES'),
  mdrExpense('5010-MDR_EXPENSE'),
  roundingAdj('5020-ROUNDING_ADJ');

  const AccountCode(this.code);

  final String code;

  static AccountCode fromCode(String value) {
    return switch (value) {
      '1010-CASH' => AccountCode.cash,
      '1020-MERCHANT_CLEARING' => AccountCode.merchantClearing,
      '1030-WALLET_ESCROW' => AccountCode.walletEscrow,
      '2010-TAX_PAYABLE' => AccountCode.taxPayable,
      '2020-UNSETTLED_HOLD' => AccountCode.unsettledHold,
      '4010-GROSS_SALES' => AccountCode.grossSales,
      '5010-MDR_EXPENSE' => AccountCode.mdrExpense,
      '5020-ROUNDING_ADJ' => AccountCode.roundingAdj,
      _ => throw ArgumentError.value(value, 'value', 'Unknown AccountCode'),
    };
  }
}
