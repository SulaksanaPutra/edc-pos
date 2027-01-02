import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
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

final class CapabilityRegistry {
  const CapabilityRegistry({
    this.registerSearchActions = const <String, RegisterSearchActionCapability>{},
    this.registerHeaderActions = const <String, RegisterHeaderActionCapability>{},
    this.registerWorkspaceTabs = const <String, RegisterWorkspaceTabCapability>{},
    this.cartHeaderActions = const <String, CartHeaderActionCapability>{},
    this.cartAddons = const <String, CartAddonCapability>{},
    this.cartFooterActions = const <String, CartFooterActionCapability>{},
    this.catalogCards = const <String, CatalogCardCapability>{},
    this.cartItems = const <String, CartItemsCapability>{},
    this.paymentRails = const <String, PaymentRailCapability>{},
  });

  factory CapabilityRegistry.fromCapabilities(Iterable<PosCapability> capabilities) {
    final seenIds = <String>{};
    final searchActions = <String, RegisterSearchActionCapability>{};
    final headerActions = <String, RegisterHeaderActionCapability>{};
    final workspaceTabs = <String, RegisterWorkspaceTabCapability>{};
    final cartHeaderActions = <String, CartHeaderActionCapability>{};
    final cartAddons = <String, CartAddonCapability>{};
    final cartFooterActions = <String, CartFooterActionCapability>{};
    final catalogCards = <String, CatalogCardCapability>{};
    final cartItems = <String, CartItemsCapability>{};
    final paymentRails = <String, PaymentRailCapability>{};

    for (final capability in capabilities) {
      final id = capability.id.trim();
      if (id.isEmpty) {
        throw StateError('Capability id must not be empty.');
      }
      if (!seenIds.add(id)) {
        throw StateError('Duplicate capability id "$id" registered.');
      }

      var matchedSlot = false;
      if (capability case final RegisterSearchActionCapability c) {
        searchActions[id] = c;
        matchedSlot = true;
      }
      if (capability case final RegisterHeaderActionCapability c) {
        headerActions[id] = c;
        matchedSlot = true;
      }
      if (capability case final RegisterWorkspaceTabCapability c) {
        workspaceTabs[id] = c;
        matchedSlot = true;
      }
      if (capability case final CartHeaderActionCapability c) {
        cartHeaderActions[id] = c;
        matchedSlot = true;
      }
      if (capability case final CartAddonCapability c) {
        cartAddons[id] = c;
        matchedSlot = true;
      }
      if (capability case final CartFooterActionCapability c) {
        cartFooterActions[id] = c;
        matchedSlot = true;
      }
      if (capability case final CatalogCardCapability c) {
        catalogCards[id] = c;
        matchedSlot = true;
      }
      if (capability case final CartItemsCapability c) {
        cartItems[id] = c;
        matchedSlot = true;
      }
      if (capability case final PaymentRailCapability c) {
        paymentRails[id] = c;
        matchedSlot = true;
      }

      if (!matchedSlot) {
        throw StateError(
          'Capability "$id" does not implement any supported capability slot contract.',
        );
      }
    }

    return CapabilityRegistry(
      registerSearchActions: searchActions,
      registerHeaderActions: headerActions,
      registerWorkspaceTabs: workspaceTabs,
      cartHeaderActions: cartHeaderActions,
      cartAddons: cartAddons,
      cartFooterActions: cartFooterActions,
      catalogCards: catalogCards,
      cartItems: cartItems,
      paymentRails: paymentRails,
    );
  }

  final Map<String, RegisterSearchActionCapability> registerSearchActions;
  final Map<String, RegisterHeaderActionCapability> registerHeaderActions;
  final Map<String, RegisterWorkspaceTabCapability> registerWorkspaceTabs;
  final Map<String, CartHeaderActionCapability> cartHeaderActions;
  final Map<String, CartAddonCapability> cartAddons;
  final Map<String, CartFooterActionCapability> cartFooterActions;
  final Map<String, CatalogCardCapability> catalogCards;
  final Map<String, CartItemsCapability> cartItems;
  final Map<String, PaymentRailCapability> paymentRails;

  Set<String> get registeredIds => <String>{
    ...registerSearchActions.keys,
    ...registerHeaderActions.keys,
    ...registerWorkspaceTabs.keys,
    ...cartHeaderActions.keys,
    ...cartAddons.keys,
    ...cartFooterActions.keys,
    ...catalogCards.keys,
    ...cartItems.keys,
    ...paymentRails.keys,
  };

  void validateEnabledIds(List<String> enabledIds) {
    final known = registeredIds;
    final seen = <String>{};
    for (final rawId in enabledIds) {
      final id = rawId.trim();
      if (id.isEmpty) {
        throw StateError('Enabled capability id must not be empty.');
      }
      if (!seen.add(id)) {
        throw StateError('Duplicate enabled capability id "$id".');
      }
      if (!known.contains(id)) {
        final sortedKnown = known.toList()..sort();
        throw StateError(
          'Unknown capability id "$id". Registered capabilities: ${sortedKnown.join(', ')}',
        );
      }
    }
  }

  ActiveTenantCapabilities resolveActiveCapabilities({
    required List<String> enabledIds,
    required bool allowSplitPayment,
    bool allowResellerSales = false,
    bool requirePaymentRail = true,
  }) {
    validateEnabledIds(enabledIds);
    final normalizedIds = <String>[for (final id in enabledIds) id.trim()];
    final rails = resolvePaymentRails(normalizedIds);
    if (requirePaymentRail && rails.isEmpty) {
      throw StateError('Tenant must enable at least one payment rail capability.');
    }
    return ActiveTenantCapabilities(
      searchActions: resolveSearchActions(normalizedIds),
      headerActions: resolveHeaderActions(normalizedIds),
      workspaceTabs: resolveWorkspaceTabs(normalizedIds),
      cartHeaderActions: resolveCartHeaderActions(normalizedIds),
      cartAddons: resolveCartAddons(normalizedIds),
      cartFooterActions: resolveCartFooterActions(normalizedIds),
      catalogCard: resolveCatalogCard(normalizedIds),
      cartItems: resolveCartItems(normalizedIds),
      enabledPaymentRails: rails,
      allowSplitPayment: allowSplitPayment,
      allowResellerSales: allowResellerSales,
    );
  }

  List<RegisterSearchActionCapability> resolveSearchActions(List<String> enabledIds) {
    return <RegisterSearchActionCapability>[
      for (final id in enabledIds)
        if (registerSearchActions[id] case final capability?) capability,
    ];
  }

  List<RegisterHeaderActionCapability> resolveHeaderActions(List<String> enabledIds) {
    return <RegisterHeaderActionCapability>[
      for (final id in enabledIds)
        if (registerHeaderActions[id] case final capability?) capability,
    ];
  }

  List<RegisterWorkspaceTabCapability> resolveWorkspaceTabs(List<String> enabledIds) {
    return <RegisterWorkspaceTabCapability>[
      for (final id in enabledIds)
        if (registerWorkspaceTabs[id] case final capability?) capability,
    ];
  }

  List<CartHeaderActionCapability> resolveCartHeaderActions(List<String> enabledIds) {
    return <CartHeaderActionCapability>[
      for (final id in enabledIds)
        if (cartHeaderActions[id] case final capability?) capability,
    ];
  }

  List<CartAddonCapability> resolveCartAddons(List<String> enabledIds) {
    return <CartAddonCapability>[
      for (final id in enabledIds)
        if (cartAddons[id] case final capability?) capability,
    ];
  }

  List<CartFooterActionCapability> resolveCartFooterActions(List<String> enabledIds) {
    return <CartFooterActionCapability>[
      for (final id in enabledIds)
        if (cartFooterActions[id] case final capability?) capability,
    ];
  }

  CatalogCardCapability? resolveCatalogCard(List<String> enabledIds) {
    final cards = <CatalogCardCapability>[
      for (final id in enabledIds)
        if (catalogCards[id] case final capability?) capability,
    ];
    if (cards.length > 1) {
      throw StateError(
        'Tenant must enable only one catalog card. Enabled: ${cards.map((c) => c.id).join(', ')}',
      );
    }
    return cards.isEmpty ? null : cards.first;
  }

  CartItemsCapability? resolveCartItems(List<String> enabledIds) {
    final views = <CartItemsCapability>[
      for (final id in enabledIds)
        if (cartItems[id] case final capability?) capability,
    ];
    if (views.length > 1) {
      throw StateError(
        'Tenant must enable only one cart items view. Enabled: '
        '${views.map((c) => c.id).join(', ')}',
      );
    }
    return views.isEmpty ? null : views.first;
  }

  List<PaymentRailCapability> resolvePaymentRails(List<String> enabledIds) {
    return <PaymentRailCapability>[
      for (final id in enabledIds)
        if (paymentRails[id] case final capability?) capability,
    ];
  }
}
