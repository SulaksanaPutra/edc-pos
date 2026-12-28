/// Lifecycle status of a customer-facing self-checkout kiosk session.
enum SelfCheckoutSessionStatus {
  active('ACTIVE'),
  assistancePending('ASSISTANCE_PENDING'),
  completed('COMPLETED'),
  cancelled('CANCELLED');

  const SelfCheckoutSessionStatus(this.wireValue);

  final String wireValue;

  static SelfCheckoutSessionStatus fromWireValue(String value) {
    return SelfCheckoutSessionStatus.values.firstWhere(
      (entry) => entry.wireValue == value,
      orElse: () => SelfCheckoutSessionStatus.active,
    );
  }
}
