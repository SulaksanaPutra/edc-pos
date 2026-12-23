enum ShiftStatus {
  open('OPEN'),
  locked('LOCKED'),
  closed('CLOSED');

  const ShiftStatus(this.wireValue);

  final String wireValue;

  static ShiftStatus fromWireValue(String value) {
    return ShiftStatus.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown ShiftStatus'),
    );
  }
}
