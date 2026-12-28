enum AccessMode {
  selfCheckout('SELF_CHECKOUT'),
  cashierAdmin('CASHIER_ADMIN');

  const AccessMode(this.wireValue);

  final String wireValue;

  bool get isSelfCheckout => this == AccessMode.selfCheckout;
  bool get isCashierAdmin => this == AccessMode.cashierAdmin;
}
