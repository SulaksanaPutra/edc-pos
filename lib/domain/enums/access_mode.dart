enum AccessMode {
  selfCheckout('SELF_CHECKOUT'),
  cashierAdmin('CASHIER_ADMIN'),
  reseller('RESELLER');

  const AccessMode(this.wireValue);

  final String wireValue;

  static AccessMode fromWireValue(String value) {
    return AccessMode.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => throw ArgumentError.value(value, 'value', 'Unknown AccessMode'),
    );
  }

  bool get isSelfCheckout => this == AccessMode.selfCheckout;
  bool get isCashierAdmin => this == AccessMode.cashierAdmin;
  bool get isReseller => this == AccessMode.reseller;
}
