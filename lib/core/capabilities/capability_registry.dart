import 'package:pos/core/capabilities/contracts/cart_addon_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_header_action_capability.dart';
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
    this.paymentRails = const <String, PaymentRailCapability>{},
  });

  factory CapabilityRegistry.fromCapabilities(Iterable<PosCapability> capabilities) {
    final searchActions = <String, RegisterSearchActionCapability>{};
    final headerActions = <String, RegisterHeaderActionCapability>{};
    final workspaceTabs = <String, RegisterWorkspaceTabCapability>{};
    final cartHeaderActions = <String, CartHeaderActionCapability>{};
    final cartAddons = <String, CartAddonCapability>{};
    final cartFooterActions = <String, CartFooterActionCapability>{};
    final paymentRails = <String, PaymentRailCapability>{};

    for (final capability in capabilities) {
      if (capability case final RegisterSearchActionCapability c) {
        searchActions[c.id] = c;
      }
      if (capability case final RegisterHeaderActionCapability c) {
        headerActions[c.id] = c;
      }
      if (capability case final RegisterWorkspaceTabCapability c) {
        workspaceTabs[c.id] = c;
      }
      if (capability case final CartHeaderActionCapability c) {
        cartHeaderActions[c.id] = c;
      }
      if (capability case final CartAddonCapability c) {
        cartAddons[c.id] = c;
      }
      if (capability case final CartFooterActionCapability c) {
        cartFooterActions[c.id] = c;
      }
      if (capability case final PaymentRailCapability c) {
        paymentRails[c.id] = c;
      }
    }

    return CapabilityRegistry(
      registerSearchActions: searchActions,
      registerHeaderActions: headerActions,
      registerWorkspaceTabs: workspaceTabs,
      cartHeaderActions: cartHeaderActions,
      cartAddons: cartAddons,
      cartFooterActions: cartFooterActions,
      paymentRails: paymentRails,
    );
  }

  final Map<String, RegisterSearchActionCapability> registerSearchActions;
  final Map<String, RegisterHeaderActionCapability> registerHeaderActions;
  final Map<String, RegisterWorkspaceTabCapability> registerWorkspaceTabs;
  final Map<String, CartHeaderActionCapability> cartHeaderActions;
  final Map<String, CartAddonCapability> cartAddons;
  final Map<String, CartFooterActionCapability> cartFooterActions;
  final Map<String, PaymentRailCapability> paymentRails;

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

  List<PaymentRailCapability> resolvePaymentRails(List<String> enabledIds) {
    return <PaymentRailCapability>[
      for (final id in enabledIds)
        if (paymentRails[id] case final capability?) capability,
    ];
  }
}
