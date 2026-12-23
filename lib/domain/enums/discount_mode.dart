enum DiscountMode {
  none('none'),
  member10('member10');

  const DiscountMode(this.wireValue);

  final String wireValue;

  static DiscountMode fromWireValue(String value) {
    return DiscountMode.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown DiscountMode'),
    );
  }
}
