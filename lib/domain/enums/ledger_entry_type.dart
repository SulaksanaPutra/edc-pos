enum LedgerEntryType {
  capture('capture'),
  taxAccrual('taxAccrual'),
  mdrExpense('mdrExpense'),
  cashRounding('cashRounding'),
  depositUse('depositUse'),
  hold('hold'),
  releaseHold('releaseHold'),
  voidTransaction('voidTransaction'),
  refund('refund');

  const LedgerEntryType(this.wireValue);

  final String wireValue;

  static LedgerEntryType fromWireValue(String value) {
    return LedgerEntryType.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown LedgerEntryType'),
    );
  }
}
