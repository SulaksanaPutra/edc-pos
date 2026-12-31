import 'package:pos/core/copy/localized_pos_copy.dart';
import 'package:pos/core/theme/pos_palette.dart';

final class PosTenantProfile {
  const PosTenantProfile({
    required this.id,
    required this.appTitle,
    required this.palette,
    required this.copy,
    required this.enabledCapabilities,
    this.allowSplitPayment = true,
  });

  final String id;
  final String appTitle;
  final PosPalette palette;
  final LocalizedPosCopy copy;
  final List<String> enabledCapabilities;
  final bool allowSplitPayment;
}
