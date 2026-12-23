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
    return switch (value) {
      'draft' => OrderStatus.draft,
      'locked' => OrderStatus.locked,
      'paid' => OrderStatus.paid,
      'partiallyRefunded' => OrderStatus.partiallyRefunded,
      'voided' => OrderStatus.voided,
      'cancelled' => OrderStatus.cancelled,
      _ => throw ArgumentError.value(value, 'value', 'Unknown OrderStatus'),
    };
  }
}
