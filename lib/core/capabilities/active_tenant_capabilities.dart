import 'package:pos/core/capabilities/contracts/cart_addon_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_header_action_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_items_capability.dart';
import 'package:pos/core/capabilities/contracts/catalog_card_capability.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';
import 'package:pos/core/capabilities/contracts/register_header_action_capability.dart';
import 'package:pos/core/capabilities/contracts/register_search_action_capability.dart';
import 'package:pos/core/capabilities/contracts/register_workspace_tab_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';

final class ActiveTenantCapabilities {
  const ActiveTenantCapabilities({
    required this.enabledPaymentRails,
    required this.allowSplitPayment,
    required this.allowResellerSales,
    this.searchActions = const <RegisterSearchActionCapability>[],
    this.headerActions = const <RegisterHeaderActionCapability>[],
    this.workspaceTabs = const <RegisterWorkspaceTabCapability>[],
    this.cartHeaderActions = const <CartHeaderActionCapability>[],
    this.cartAddons = const <CartAddonCapability>[],
    this.cartFooterActions = const <CartFooterActionCapability>[],
    this.catalogCard,
    this.cartItems,
  });

  final List<RegisterSearchActionCapability> searchActions;
  final List<RegisterHeaderActionCapability> headerActions;
  final List<RegisterWorkspaceTabCapability> workspaceTabs;
  final List<CartHeaderActionCapability> cartHeaderActions;
  final List<CartAddonCapability> cartAddons;
  final List<CartFooterActionCapability> cartFooterActions;
  final CatalogCardCapability? catalogCard;
  final CartItemsCapability? cartItems;
  final List<PaymentRailCapability> enabledPaymentRails;
  final bool allowSplitPayment;
  final bool allowResellerSales;

  ActiveTenantCapabilities forAccessMode(AccessMode accessMode) {
    List<T> allowed<T extends PosCapability>(List<T> capabilities) => capabilities
        .where((capability) => capability.allowedAccessModes.contains(accessMode))
        .toList(growable: false);

    final card = catalogCard;
    final items = cartItems;
    return ActiveTenantCapabilities(
      searchActions: allowed(searchActions),
      headerActions: allowed(headerActions),
      workspaceTabs: allowed(workspaceTabs),
      cartHeaderActions: allowed(cartHeaderActions),
      cartAddons: allowed(cartAddons),
      cartFooterActions: allowed(cartFooterActions),
      catalogCard: card != null && card.allowedAccessModes.contains(accessMode) ? card : null,
      cartItems: items != null && items.allowedAccessModes.contains(accessMode) ? items : null,
      enabledPaymentRails: allowed(enabledPaymentRails),
      allowSplitPayment: allowSplitPayment && accessMode.isCashierAdmin,
      allowResellerSales: allowResellerSales,
    );
  }
}
