enum DiscountMode {
  none('none'),
  member10('member10');

  const DiscountMode(this.wireValue);

  final String wireValue;

  static DiscountMode fromWireValue(String value) {
    return switch (value) {
      'none' => DiscountMode.none,
      'member10' => DiscountMode.member10,
      _ => throw ArgumentError.value(value, 'value', 'Unknown DiscountMode'),
    };
  }
}
