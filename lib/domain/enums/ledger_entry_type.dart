enum LedgerEntryType {
  capture('capture'),
  taxAccrual('taxAccrual'),
  mdrExpense('mdrExpense'),
  cashRounding('cashRounding'),
  hold('hold'),
  releaseHold('releaseHold'),
  voidTransaction('voidTransaction'),
  refund('refund');

  const LedgerEntryType(this.wireValue);

  final String wireValue;

  static LedgerEntryType fromWireValue(String value) {
    return switch (value) {
      'capture' => LedgerEntryType.capture,
      'taxAccrual' => LedgerEntryType.taxAccrual,
      'mdrExpense' => LedgerEntryType.mdrExpense,
      'cashRounding' => LedgerEntryType.cashRounding,
      'hold' => LedgerEntryType.hold,
      'releaseHold' => LedgerEntryType.releaseHold,
      'voidTransaction' => LedgerEntryType.voidTransaction,
      'refund' => LedgerEntryType.refund,
      _ => throw ArgumentError.value(value, 'value', 'Unknown LedgerEntryType'),
    };
  }
}
