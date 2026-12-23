enum ShiftStatus {
  open('OPEN'),
  locked('LOCKED'),
  closed('CLOSED');

  const ShiftStatus(this.wireValue);

  final String wireValue;

  static ShiftStatus fromWireValue(String value) {
    return switch (value) {
      'OPEN' => ShiftStatus.open,
      'LOCKED' => ShiftStatus.locked,
      'CLOSED' => ShiftStatus.closed,
      _ => throw ArgumentError.value(value, 'value', 'Unknown ShiftStatus'),
    };
  }
}
