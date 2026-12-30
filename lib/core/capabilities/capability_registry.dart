import 'package:pos/core/capabilities/cart_addon_capability.dart';
import 'package:pos/core/capabilities/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/cart_header_action_capability.dart';
import 'package:pos/core/capabilities/payment_rail_capability.dart';
import 'package:pos/core/capabilities/register_header_action_capability.dart';
import 'package:pos/core/capabilities/register_search_action_capability.dart';
import 'package:pos/core/capabilities/register_workspace_tab_capability.dart';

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
