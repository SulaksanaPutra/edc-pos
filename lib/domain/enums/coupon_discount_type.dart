enum CouponDiscountType {
  percentage('PERCENTAGE'),
  fixed('FIXED');

  const CouponDiscountType(this.wireValue);

  final String wireValue;

  static CouponDiscountType fromWireValue(String value) {
    final normalized = value.trim().toUpperCase();
    return CouponDiscountType.values.firstWhere(
      (entry) => entry.wireValue == normalized,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown CouponDiscountType'),
    );
  }
}
