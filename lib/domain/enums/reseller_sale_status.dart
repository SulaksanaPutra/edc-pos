enum ResellerSaleStatus {
  unpaid('unpaid'),
  partlyPaid('partly_paid'),
  paid('paid'),
  partiallyRefunded('partially_refunded'),
  refunded('refunded');

  const ResellerSaleStatus(this.wireValue);

  final String wireValue;

  static ResellerSaleStatus fromWireValue(String value) {
    for (final status in ResellerSaleStatus.values) {
      if (status.wireValue == value) {
        return status;
      }
    }
    throw FormatException('Unknown ResellerSaleStatus: $value');
  }
}
