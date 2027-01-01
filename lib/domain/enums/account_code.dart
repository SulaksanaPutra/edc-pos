enum AccountCode {
  cash('1010-CASH'),
  merchantClearing('1020-MERCHANT_CLEARING'),
  walletEscrow('1030-WALLET_ESCROW'),
  taxPayable('2010-TAX_PAYABLE'),
  unsettledHold('2020-UNSETTLED_HOLD'),
  customerDeposits('2030-CUSTOMER_DEPOSITS'),
  grossSales('4010-GROSS_SALES'),
  mdrExpense('5010-MDR_EXPENSE'),
  roundingAdj('5020-ROUNDING_ADJ');

  const AccountCode(this.wireValue);

  final String wireValue;

  static AccountCode fromWireValue(String value) {
    return AccountCode.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown AccountCode'),
    );
  }
}
