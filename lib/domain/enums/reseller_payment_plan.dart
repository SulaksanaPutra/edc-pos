import 'package:pos/domain/value_objects/money.dart';

enum ResellerPaymentPlan {
  full('full'),
  half('half'),
  atCheckIn('at_check_in');

  const ResellerPaymentPlan(this.wireValue);

  final String wireValue;

  Money dueNow(Money total) => switch (this) {
    ResellerPaymentPlan.full => total,
    ResellerPaymentPlan.half => Money((total.minor + 1) ~/ 2, total.currency),
    ResellerPaymentPlan.atCheckIn => Money.zero(total.currency),
  };

  static ResellerPaymentPlan fromWireValue(String value) {
    for (final plan in ResellerPaymentPlan.values) {
      if (plan.wireValue == value) {
        return plan;
      }
    }
    throw FormatException('Unknown ResellerPaymentPlan: $value');
  }
}
