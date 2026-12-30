import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/cart_addon_capability.dart';
import 'package:pos/core/capabilities/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/cart_header_action_capability.dart';
import 'package:pos/core/capabilities/payment_rail_capability.dart';
import 'package:pos/core/capabilities/register_header_action_capability.dart';
import 'package:pos/core/capabilities/register_search_action_capability.dart';
import 'package:pos/core/capabilities/register_workspace_tab_capability.dart';
import 'package:pos/core/routing/single_flight_nav_guard.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/fsm/idempotency_guard.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/features/payment_execution/application/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/application/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/application/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/application/virtual_account_rail_capability.dart';
import 'package:pos/features/register/application/booking_lookup_capability.dart';
import 'package:pos/features/register/application/coupon_redeem_capability.dart';
import 'package:pos/features/register/application/custom_keypad_capability.dart';
import 'package:pos/features/register/application/held_orders_capability.dart';
import 'package:pos/features/register/application/sku_scanner_capability.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:pos/tenants/pos_tenant_profile.dart';

ActiveTenantCapabilities buildActiveTenantCapabilities({
  required PosTenantProfile tenantProfile,
  BookingPort? bookingPort,
  CouponPort? couponPort,
}) {
  const heldOrders = HeldOrdersCapability();
  final registry = CapabilityRegistry(
    registerSearchActions: <String, RegisterSearchActionCapability>{
      'sku_scanner': const SkuScannerCapability(),
      ...tenantProfile.registerSearchActionOverrides,
    },
    registerHeaderActions: <String, RegisterHeaderActionCapability>{
      'booking_lookup': BookingLookupCapability(bookingPort: bookingPort),
      ...tenantProfile.registerHeaderActionOverrides,
    },
    registerWorkspaceTabs: <String, RegisterWorkspaceTabCapability>{
      'custom_keypad': const CustomKeypadCapability(),
      ...tenantProfile.registerWorkspaceTabOverrides,
    },
    cartHeaderActions: <String, CartHeaderActionCapability>{
      'held_orders': heldOrders,
      ...tenantProfile.cartHeaderActionOverrides,
    },
    cartAddons: <String, CartAddonCapability>{
      'coupon_redeem': CouponRedeemCapability(couponPort: couponPort),
      ...tenantProfile.cartAddonOverrides,
    },
    cartFooterActions: <String, CartFooterActionCapability>{
      'held_orders': heldOrders,
      ...tenantProfile.cartFooterActionOverrides,
    },
    paymentRails: <String, PaymentRailCapability>{
      'rail_edc_card': const EdcCardRailCapability(),
      'rail_qris': const QrisRailCapability(),
      'rail_virtual_account': const VirtualAccountRailCapability(),
      'rail_cash': const CashRailCapability(),
      ...tenantProfile.paymentRailOverrides,
    },
  );
  return ActiveTenantCapabilities(
    searchActions: registry.resolveSearchActions(tenantProfile.enabledRegisterCapabilities),
    headerActions: registry.resolveHeaderActions(tenantProfile.enabledRegisterCapabilities),
    workspaceTabs: registry.resolveWorkspaceTabs(tenantProfile.enabledRegisterCapabilities),
    cartHeaderActions: registry.resolveCartHeaderActions(tenantProfile.enabledRegisterCapabilities),
    cartAddons: registry.resolveCartAddons(tenantProfile.enabledRegisterCapabilities),
    cartFooterActions: registry.resolveCartFooterActions(tenantProfile.enabledRegisterCapabilities),
    enabledPaymentRails: registry.resolvePaymentRails(tenantProfile.enabledPaymentRails),
    allowSplitPayment: tenantProfile.allowSplitPayment,
  );
}

void registerSharedDependencies(
  GetIt sl, {
  required PosDatabase database,
  required DualClock clock,
  required WalRepositoryPort walRepository,
}) {
  sl
    ..registerSingleton<PosDatabase>(database)
    ..registerSingleton<DualClock>(clock)
    ..registerSingleton<WalRepositoryPort>(walRepository)
    ..registerSingleton<HeldOrderRepositoryPort>(HeldOrderDao(database))
    ..registerSingleton<IdempotencyGuard>(IdempotencyGuard(clock: clock))
    ..registerSingleton<LedgerJournalEngine>(const LedgerJournalEngine())
    ..registerSingleton<SingleFlightNavGuard>(SingleFlightNavGuard());
}
