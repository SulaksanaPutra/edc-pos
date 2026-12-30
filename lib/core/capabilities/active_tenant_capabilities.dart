import 'package:pos/core/capabilities/contracts/cart_addon_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_header_action_capability.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/core/capabilities/contracts/register_header_action_capability.dart';
import 'package:pos/core/capabilities/contracts/register_search_action_capability.dart';
import 'package:pos/core/capabilities/contracts/register_workspace_tab_capability.dart';

final class ActiveTenantCapabilities {
  const ActiveTenantCapabilities({
    required this.enabledPaymentRails,
    required this.allowSplitPayment,
    this.searchActions = const <RegisterSearchActionCapability>[],
    this.headerActions = const <RegisterHeaderActionCapability>[],
    this.workspaceTabs = const <RegisterWorkspaceTabCapability>[],
    this.cartHeaderActions = const <CartHeaderActionCapability>[],
    this.cartAddons = const <CartAddonCapability>[],
    this.cartFooterActions = const <CartFooterActionCapability>[],
  });

  final List<RegisterSearchActionCapability> searchActions;
  final List<RegisterHeaderActionCapability> headerActions;
  final List<RegisterWorkspaceTabCapability> workspaceTabs;
  final List<CartHeaderActionCapability> cartHeaderActions;
  final List<CartAddonCapability> cartAddons;
  final List<CartFooterActionCapability> cartFooterActions;
  final List<PaymentRailCapability> enabledPaymentRails;
  final bool allowSplitPayment;
}
