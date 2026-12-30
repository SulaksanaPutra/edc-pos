import 'package:pos/core/capabilities/cart_addon_capability.dart';
import 'package:pos/core/capabilities/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/cart_header_action_capability.dart';
import 'package:pos/core/capabilities/payment_rail_capability.dart';
import 'package:pos/core/capabilities/register_header_action_capability.dart';
import 'package:pos/core/capabilities/register_search_action_capability.dart';
import 'package:pos/core/capabilities/register_workspace_tab_capability.dart';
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
    this.registerSearchActionOverrides = const <String, RegisterSearchActionCapability>{},
    this.registerHeaderActionOverrides = const <String, RegisterHeaderActionCapability>{},
    this.registerWorkspaceTabOverrides = const <String, RegisterWorkspaceTabCapability>{},
    this.cartHeaderActionOverrides = const <String, CartHeaderActionCapability>{},
    this.cartAddonOverrides = const <String, CartAddonCapability>{},
    this.cartFooterActionOverrides = const <String, CartFooterActionCapability>{},
    this.paymentRailOverrides = const <String, PaymentRailCapability>{},
    this.allowSplitPayment = true,
  });

  final String id;
  final String appTitle;
  final PosPalette palette;
  final PosCopy copy;
  final List<String> enabledRegisterCapabilities;
  final List<String> enabledPaymentRails;
  final Map<String, RegisterSearchActionCapability> registerSearchActionOverrides;
  final Map<String, RegisterHeaderActionCapability> registerHeaderActionOverrides;
  final Map<String, RegisterWorkspaceTabCapability> registerWorkspaceTabOverrides;
  final Map<String, CartHeaderActionCapability> cartHeaderActionOverrides;
  final Map<String, CartAddonCapability> cartAddonOverrides;
  final Map<String, CartFooterActionCapability> cartFooterActionOverrides;
  final Map<String, PaymentRailCapability> paymentRailOverrides;
  final bool allowSplitPayment;
}
