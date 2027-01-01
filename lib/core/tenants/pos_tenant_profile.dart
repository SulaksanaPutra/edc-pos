import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/theme/tokens.dart';

final class PosTenantProfile {
  const PosTenantProfile({
    required this.id,
    required this.appTitle,
    required this.copy,
    required this.enabledCapabilities,
    this.tokens = PosTokenResolver.defaults,
    this.allowSplitPayment = true,
    this.allowResellerSales = true,
  });

  final String id;
  final String appTitle;
  final PosTokenSet tokens;
  final LocalizedPosCopy copy;
  final List<String> enabledCapabilities;
  final bool allowSplitPayment;
  final bool allowResellerSales;
}
