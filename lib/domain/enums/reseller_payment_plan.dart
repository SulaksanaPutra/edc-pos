enum ResellerPaymentPlan {
  full('full'),
  partial('partial'),
  atCheckIn('at_check_in');

  const ResellerPaymentPlan(this.wireValue);

  final String wireValue;

  static ResellerPaymentPlan fromWireValue(String value) {
    for (final plan in ResellerPaymentPlan.values) {
      if (plan.wireValue == value) {
        return plan;
      }
    }
    throw FormatException('Unknown ResellerPaymentPlan: $value');
  }
}
