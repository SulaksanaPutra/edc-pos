import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/theme/pos_palette.dart';

final class PosTenantProfile {
  const PosTenantProfile({
    required this.id,
    required this.appTitle,
    required this.palette,
    required this.copy,
    required this.enabledRegisterCapabilities,
    required this.enabledPaymentRails,
    this.allowSplitPayment = true,
  });

  final String id;
  final String appTitle;
  final PosPalette palette;
  final PosCopy copy;
  final List<String> enabledRegisterCapabilities;
  final List<String> enabledPaymentRails;
  final bool allowSplitPayment;

  bool hasCapability(String capabilityId) => enabledRegisterCapabilities.contains(capabilityId);

  bool hasPaymentRail(String railId) => enabledPaymentRails.contains(railId);
}
