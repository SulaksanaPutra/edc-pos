import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/routing/single_flight_nav_guard.dart';
import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/fsm/idempotency_guard.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/features/payment_execution/capabilities/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/virtual_account_rail_capability.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/register/capabilities/booking_lookup_capability.dart';
import 'package:pos/features/register/capabilities/coupon_redeem_capability.dart';
import 'package:pos/features/register/capabilities/custom_keypad_capability.dart';
import 'package:pos/features/register/capabilities/held_orders_capability.dart';
import 'package:pos/features/register/capabilities/sku_scanner_capability.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

ActiveTenantCapabilities buildActiveTenantCapabilities({
  required PosTenantModule tenant,
  GetIt? locator,
  Dio? bffDio,
  BookingPort? bookingPort,
  CouponPort? couponPort,
  ReceiptPrinterPort? receiptPrinterPort,
  WalRepositoryPort? walRepository,
  HardwareProfile? hardwareProfile,
}) {
  final tenantProfile = tenant.profile;
  Future<void> printBookingCheckInReceipt(Booking booking) async {
    if (receiptPrinterPort == null) {
      return;
    }
    final config = walRepository != null ? await walRepository.getTerminalConfig() : null;
    final lines = ReceiptPrintFormatter.formatBookingCheckInLines(
      booking: booking,
      printCountBeforeIncrement: 0,
      terminalConfig: config,
      lineWidth: hardwareProfile?.receiptWidthChars,
    );
    await receiptPrinterPort.printReceipt(
      ReceiptPrintRequest(
        orderId: booking.bookingCode,
        receiptNumber: '#${booking.bookingCode}',
        contentLines: lines,
        printCount: 0,
      ),
    );
  }

  final defaultCapabilities = <PosCapability>[
    const SkuScannerCapability(),
    BookingLookupCapability(
      bookingPort: bookingPort,
      onCheckInCompleted: receiptPrinterPort != null ? printBookingCheckInReceipt : null,
    ),
    const CustomKeypadCapability(),
    const HeldOrdersCapability(),
    CouponRedeemCapability(couponPort: couponPort),
    const EdcCardRailCapability(),
    const QrisRailCapability(),
    const VirtualAccountRailCapability(),
    const CashRailCapability(),
  ];

  final tenantCapabilities = tenant.registerCapabilities(
    locator: locator ?? GetIt.instance,
    bffDio: bffDio,
  );

  final registry = CapabilityRegistry.fromCapabilities(<PosCapability>[
    ...defaultCapabilities,
    ...tenantCapabilities,
  ]);

  return ActiveTenantCapabilities(
    searchActions: registry.resolveSearchActions(tenantProfile.enabledCapabilities),
    headerActions: registry.resolveHeaderActions(tenantProfile.enabledCapabilities),
    workspaceTabs: registry.resolveWorkspaceTabs(tenantProfile.enabledCapabilities),
    cartHeaderActions: registry.resolveCartHeaderActions(tenantProfile.enabledCapabilities),
    cartAddons: registry.resolveCartAddons(tenantProfile.enabledCapabilities),
    cartFooterActions: registry.resolveCartFooterActions(tenantProfile.enabledCapabilities),
    enabledPaymentRails: registry.resolvePaymentRails(tenantProfile.enabledCapabilities),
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
