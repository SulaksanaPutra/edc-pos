enum BatchStatus {
  open('OPEN'),
  settled('SETTLED');

  const BatchStatus(this.wireValue);

  final String wireValue;

  static BatchStatus fromWireValue(String value) {
    return BatchStatus.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown BatchStatus'),
    );
  }
}
