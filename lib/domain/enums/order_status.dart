enum OrderStatus {
  draft('draft'),
  locked('locked'),
  paid('paid'),
  partiallyRefunded('partiallyRefunded'),
  voided('voided'),
  cancelled('cancelled');

  const OrderStatus(this.wireValue);

  final String wireValue;

  static OrderStatus fromWireValue(String value) {
    return OrderStatus.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown OrderStatus'),
    );
  }
}
