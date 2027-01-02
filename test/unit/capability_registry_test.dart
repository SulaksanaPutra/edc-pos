import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/contracts/payment_rail_capability.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/payment_execution/capabilities/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/virtual_account_rail_capability.dart';
import 'package:pos/features/register/capabilities/cart_items_capability.dart';
import 'package:pos/features/register/capabilities/cart_table_capability.dart';
import 'package:pos/features/register/capabilities/product_card_capability.dart';
import 'package:pos/features/register/capabilities/sku_scanner_capability.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_bloc.dart';
import 'package:pos/tenants/default/default_module.dart';
import 'package:pos/tenants/default/default_profile.dart';
import 'package:pos/tenants/lumina/features/register/capabilities/lumina_product_card_capability.dart';
import 'package:pos/tenants/lumina/lumina_module.dart';
import 'package:pos/tenants/lumina/lumina_profile.dart';
import 'package:pos/tenants/senja/senja_module.dart';
import 'package:pos/tenants/senja/senja_profile.dart';
import 'package:pos/tenants/tenant_resolver.dart';

import 'support/store_money_fixtures.dart';
import 'support/stub_bff.dart';

final class _OrphanCapability implements PosCapability {
  const _OrphanCapability(this.id);

  @override
  final String id;

  @override
  Set<AccessMode> get allowedAccessModes => AccessMode.values.toSet();
}

void main() {
  const registry = CapabilityRegistry(
    paymentRails: <String, PaymentRailCapability>{
      'rail_edc_card': EdcCardRailCapability(),
      'rail_qris': QrisRailCapability(),
      'rail_virtual_account': VirtualAccountRailCapability(),
      'rail_cash': CashRailCapability(),
    },
  );

  test('TenantResolver resolves registered tenants and throws on unknown or empty IDs', () {
    expect(TenantResolver.resolve(tenantId: 'default').profile.id, DefaultProfile.profile.id);
    expect(TenantResolver.resolve(tenantId: 'lumina').profile.id, LuminaProfile.profile.id);
    expect(TenantResolver.resolve(tenantId: 'senja').profile.id, SenjaProfile.profile.id);
    expect(() => TenantResolver.resolve(tenantId: 'unknown_tenant'), throwsA(isA<StateError>()));
    expect(() => TenantResolver.resolve(tenantId: ''), throwsA(isA<StateError>()));
    expect(TenantResolver.tryResolve(tenantId: ''), isNull);
    expect(TenantResolver.tryResolve(tenantId: 'unknown_tenant'), isNull);
    expect(() => TenantResolver.resolve(tenantId: '   '), throwsA(isA<StateError>()));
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

  test(
    'CapabilityRegistry.fromCapabilities throws on duplicate, empty, or orphan capabilities',
    () {
      expect(
        () => CapabilityRegistry.fromCapabilities(const <PosCapability>[
          QrisRailCapability(),
          QrisRailCapability(),
        ]),
        throwsA(isA<StateError>()),
      );
      expect(
        () => CapabilityRegistry.fromCapabilities(const <PosCapability>[_OrphanCapability('   ')]),
        throwsA(isA<StateError>()),
      );
      expect(
        () => CapabilityRegistry.fromCapabilities(const <PosCapability>[
          _OrphanCapability('orphan_cap'),
        ]),
        throwsA(isA<StateError>()),
      );
    },
  );

  test(
    'CapabilityRegistry.resolveActiveCapabilities throws on unknown, duplicate, empty, or rail-less config',
    () {
      expect(
        () => registry.resolveActiveCapabilities(
          enabledIds: const <String>['missing_rail', 'rail_qris'],
          allowSplitPayment: false,
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        () => registry.resolveActiveCapabilities(
          enabledIds: const <String>['rail_qris', 'rail_qris'],
          allowSplitPayment: false,
        ),
        throwsA(isA<StateError>()),
      );
      expect(
        () => registry.resolveActiveCapabilities(
          enabledIds: const <String>['   '],
          allowSplitPayment: false,
        ),
        throwsA(isA<StateError>()),
      );

      final nonRailRegistry = CapabilityRegistry.fromCapabilities(const <PosCapability>[
        SkuScannerCapability(),
      ]);
      expect(
        () => nonRailRegistry.resolveActiveCapabilities(
          enabledIds: const <String>['sku_scanner'],
          allowSplitPayment: false,
        ),
        throwsA(isA<StateError>()),
      );
    },
  );

  test('buildActiveTenantCapabilities resolves all register slots for default', () {
    final caps = buildActiveTenantCapabilities(
      storeSettings: const FixedStoreSettings(),
      tenant: DefaultModule.instance,
    );

    expect(caps.searchActions.map((c) => c.id).toList(), <String>['sku_scanner']);
    expect(caps.headerActions.map((c) => c.id).toList(), <String>['booking_lookup']);
    expect(caps.workspaceTabs.map((c) => c.id).toList(), <String>['custom_keypad']);
    expect(caps.cartHeaderActions.map((c) => c.id).toList(), <String>['held_orders']);
    expect(caps.cartAddons.map((c) => c.id).toList(), <String>['coupon_redeem']);
    expect(caps.cartFooterActions.map((c) => c.id).toList(), <String>['held_orders']);
    expect(caps.catalogCard?.id, 'product_card');
    expect(caps.cartItems?.id, 'cart_items');
    expect(caps.allowSplitPayment, isTrue);
  });

  test(
    'buildActiveTenantCapabilities resolves custom overrides and omits disabled slots for lumina',
    () {
      final caps = buildActiveTenantCapabilities(
        storeSettings: const FixedStoreSettings(),
        tenant: LuminaModule.instance,
      );

      expect(caps.searchActions, isEmpty);
      expect(caps.headerActions.map((c) => c.id).toList(), <String>['lumina_booking_lookup']);
      expect(caps.workspaceTabs, isEmpty);
      expect(caps.cartHeaderActions, isEmpty);
      expect(caps.cartAddons.map((c) => c.id).toList(), <String>['coupon_redeem']);
      expect(caps.cartFooterActions, isEmpty);
      for (final mode in AccessMode.values) {
        expect(caps.forAccessMode(mode).catalogCard?.id, 'lumina_product_card');
        expect(caps.forAccessMode(mode).cartItems?.id, 'cart_items');
      }
      expect(caps.allowSplitPayment, isFalse);
    },
  );

  test('senja shows its own cart items view and card in every mode', () {
    final caps = buildActiveTenantCapabilities(
      storeSettings: const FixedStoreSettings(),
      tenant: SenjaModule.instance,
    );
    for (final mode in AccessMode.values) {
      expect(caps.forAccessMode(mode).cartItems?.id, 'cart_table');
      expect(caps.forAccessMode(mode).catalogCard?.id, 'senja_product_card');
    }
  });

  test('only a store that shows the table asks the backend for it', () async {
    for (final tenant in TenantResolver.registeredModules) {
      final bff = StubBff((_) => null);
      buildActiveTenantCapabilities(
        storeSettings: const FixedStoreSettings(),
        tenant: tenant,
        bffDio: bff.dio,
      );
      await pumpEventQueue();
      expect(
        bff.requests.map((request) => request.path).where((path) => path.contains('table-scene')),
        tenant.profile.id == 'senja' ? <String>['/v1/tenants/senja/table-scene'] : isEmpty,
        reason: tenant.profile.id,
      );
    }
  });

  test('CapabilityRegistry rejects two enabled cart items views', () {
    final table = CartTableBloc(tablePort: null);
    addTearDown(table.close);
    final views = CapabilityRegistry.fromCapabilities(<PosCapability>[
      const CartItemsListCapability(),
      CartTableCapability(table: table),
    ]);
    expect(
      () => views.resolveCartItems(const <String>['cart_items', 'cart_table']),
      throwsA(isA<StateError>()),
    );
    expect(views.resolveCartItems(const <String>[]), isNull);
  });

  test('CapabilityRegistry rejects two enabled catalog cards', () {
    final cards = CapabilityRegistry.fromCapabilities(const <PosCapability>[
      ProductCardCapability(),
      LuminaProductCardCapability(),
    ]);
    expect(
      () => cards.resolveCatalogCard(const <String>['product_card', 'lumina_product_card']),
      throwsA(isA<StateError>()),
    );
    expect(cards.resolveCatalogCard(const <String>[]), isNull);
  });

  test('every registered tenant module resolves valid active capabilities', () {
    for (final module in TenantResolver.registeredModules) {
      final caps = buildActiveTenantCapabilities(
        storeSettings: const FixedStoreSettings(),
        tenant: module,
      );
      expect(caps.enabledPaymentRails, isNotEmpty);
    }
  });
}
