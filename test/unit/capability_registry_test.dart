import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/features/payment_execution/capabilities/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/virtual_account_rail_capability.dart';
import 'package:pos/tenants/default/default_module.dart';
import 'package:pos/tenants/default/default_profile.dart';
import 'package:pos/tenants/lumina/lumina_module.dart';
import 'package:pos/tenants/lumina/lumina_profile.dart';
import 'package:pos/tenants/tenant_resolver.dart';

void main() {
  const registry = CapabilityRegistry(
    paymentRails: <String, PaymentRailCapability>{
      'rail_edc_card': EdcCardRailCapability(),
      'rail_qris': QrisRailCapability(),
      'rail_virtual_account': VirtualAccountRailCapability(),
      'rail_cash': CashRailCapability(),
    },
  );

  test('TenantResolver returns default for unknown IDs', () {
    final resolved = TenantResolver.resolve(tenantId: 'unknown_tenant');
    expect(resolved.profile.id, DefaultProfile.profile.id);
  });

  test('CapabilityRegistry resolves enabled payment rails in declared order', () {
    final defaultRails = registry.resolvePaymentRails(DefaultProfile.profile.enabledCapabilities);
    expect(defaultRails.map((r) => r.id).toList(), <String>[
      'rail_edc_card',
      'rail_qris',
      'rail_virtual_account',
      'rail_cash',
    ]);

    final luminaRails = registry.resolvePaymentRails(LuminaProfile.profile.enabledCapabilities);
    expect(luminaRails.map((r) => r.id).toList(), <String>['rail_qris', 'rail_edc_card']);
  });

  test('CapabilityRegistry silently ignores unknown rail IDs', () {
    final rails = registry.resolvePaymentRails(const <String>['missing_rail', 'rail_qris']);
    expect(rails.map((r) => r.id).toList(), <String>['rail_qris']);
  });

  test('buildActiveTenantCapabilities resolves all register slots for default', () {
    final caps = buildActiveTenantCapabilities(tenant: DefaultModule.instance);

    expect(caps.searchActions.map((c) => c.id).toList(), <String>['sku_scanner']);
    expect(caps.headerActions.map((c) => c.id).toList(), <String>['booking_lookup']);
    expect(caps.workspaceTabs.map((c) => c.id).toList(), <String>['custom_keypad']);
    expect(caps.cartHeaderActions.map((c) => c.id).toList(), <String>['held_orders']);
    expect(caps.cartAddons.map((c) => c.id).toList(), <String>['coupon_redeem']);
    expect(caps.cartFooterActions.map((c) => c.id).toList(), <String>['held_orders']);
    expect(caps.allowSplitPayment, isTrue);
  });

  test(
    'buildActiveTenantCapabilities resolves custom overrides and omits disabled slots for lumina',
    () {
      final caps = buildActiveTenantCapabilities(tenant: LuminaModule.instance);

      expect(caps.searchActions, isEmpty);
      expect(caps.headerActions.map((c) => c.id).toList(), <String>['lumina_appointment_lookup']);
      expect(caps.workspaceTabs, isEmpty);
      expect(caps.cartHeaderActions, isEmpty);
      expect(caps.cartAddons.map((c) => c.id).toList(), <String>['coupon_redeem']);
      expect(caps.cartFooterActions, isEmpty);
      expect(caps.allowSplitPayment, isFalse);
    },
  );
}
