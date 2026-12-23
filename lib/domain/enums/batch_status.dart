enum BatchStatus {
  open('OPEN'),
  settled('SETTLED');

  const BatchStatus(this.wireValue);

  final String wireValue;

  static BatchStatus fromWireValue(String value) {
    return switch (value) {
      'OPEN' => BatchStatus.open,
      'SETTLED' => BatchStatus.settled,
      _ => throw ArgumentError.value(value, 'value', 'Unknown BatchStatus'),
    };
  }
}
