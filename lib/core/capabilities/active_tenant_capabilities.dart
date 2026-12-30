import 'package:pos/core/capabilities/payment_rail_capability.dart';

final class ActiveTenantCapabilities {
  const ActiveTenantCapabilities({
    required this.enabledRegisterCapabilities,
    required this.enabledPaymentRails,
    required this.allowSplitPayment,
  });

  final Set<String> enabledRegisterCapabilities;
  final List<PaymentRailCapability> enabledPaymentRails;
  final bool allowSplitPayment;

  bool hasCapability(String id) => enabledRegisterCapabilities.contains(id);
}
