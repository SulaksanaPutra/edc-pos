import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/payment_rail_capability.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/features/payment_execution/application/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/application/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/application/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/application/virtual_account_rail_capability.dart';
import 'package:pos/tenants/retail_default/retail_default_profile.dart';
import 'package:pos/tenants/salon_booking/salon_booking_profile.dart';
import 'package:pos/tenants/tenant_profile_resolver.dart';

void main() {
  const registry = CapabilityRegistry(
    paymentRails: <String, PaymentRailCapability>{
      'rail_edc_card': EdcCardRailCapability(),
      'rail_qris': QrisRailCapability(),
      'rail_virtual_account': VirtualAccountRailCapability(),
      'rail_cash': CashRailCapability(),
    },
  );

  test('TenantProfileResolver returns retail_default for unknown IDs', () {
    final resolved = TenantProfileResolver.resolve(tenantId: 'unknown_tenant');
    expect(resolved.id, RetailDefaultProfile.profile.id);
  });

  test('CapabilityRegistry resolves enabled payment rails in declared order', () {
    final retailRails = registry.resolvePaymentRails(
      RetailDefaultProfile.profile.enabledPaymentRails,
    );
    expect(retailRails.map((r) => r.id).toList(), <String>[
      'rail_edc_card',
      'rail_qris',
      'rail_virtual_account',
      'rail_cash',
    ]);

    final salonRails = registry.resolvePaymentRails(
      SalonBookingProfile.profile.enabledPaymentRails,
    );
    expect(salonRails.map((r) => r.id).toList(), <String>['rail_qris', 'rail_edc_card']);
  });

  test('CapabilityRegistry silently ignores unknown rail IDs', () {
    final rails = registry.resolvePaymentRails(const <String>['missing_rail', 'rail_qris']);
    expect(rails.map((r) => r.id).toList(), <String>['rail_qris']);
  });

  test('buildActiveTenantCapabilities resolves all register slots for retail_default', () {
    final caps = buildActiveTenantCapabilities(tenantProfile: RetailDefaultProfile.profile);

    expect(caps.searchActions.map((c) => c.id).toList(), <String>['sku_scanner']);
    expect(caps.headerActions.map((c) => c.id).toList(), <String>['booking_lookup']);
    expect(caps.workspaceTabs.map((c) => c.id).toList(), <String>['custom_keypad']);
    expect(caps.cartHeaderActions.map((c) => c.id).toList(), <String>['held_orders']);
    expect(caps.cartAddons.map((c) => c.id).toList(), <String>['coupon_redeem']);
    expect(caps.cartFooterActions.map((c) => c.id).toList(), <String>['held_orders']);
    expect(caps.allowSplitPayment, isTrue);
  });

  test(
    'buildActiveTenantCapabilities resolves custom overrides and omits disabled slots for salon_booking',
    () {
      final caps = buildActiveTenantCapabilities(tenantProfile: SalonBookingProfile.profile);

      expect(caps.searchActions, isEmpty);
      expect(caps.headerActions.map((c) => c.id).toList(), <String>['salon_appointment_lookup']);
      expect(caps.workspaceTabs, isEmpty);
      expect(caps.cartHeaderActions, isEmpty);
      expect(caps.cartAddons.map((c) => c.id).toList(), <String>['coupon_redeem']);
      expect(caps.cartFooterActions, isEmpty);
      expect(caps.allowSplitPayment, isFalse);
    },
  );
}
