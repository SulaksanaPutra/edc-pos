import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/adapters/database/daos/order_reversal_dao.dart';
import 'package:pos/adapters/gateway/cart_table_bff_adapter.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/fsm/idempotency_guard.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/payment_execution/capabilities/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/capabilities/virtual_account_rail_capability.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/register/capabilities/booking_lookup_capability.dart';
import 'package:pos/features/register/capabilities/cart_items_capability.dart';
import 'package:pos/features/register/capabilities/cart_table_capability.dart';
import 'package:pos/features/register/capabilities/coupon_redeem_capability.dart';
import 'package:pos/features/register/capabilities/custom_keypad_capability.dart';
import 'package:pos/features/register/capabilities/held_orders_capability.dart';
import 'package:pos/features/register/capabilities/product_card_capability.dart';
import 'package:pos/features/register/capabilities/sku_scanner_capability.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_event.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/store_settings_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

ActiveTenantCapabilities buildActiveTenantCapabilities({
  required PosTenantModule tenant,
  required StoreSettingsPort storeSettings,
  GetIt? locator,
  Dio? bffDio,
  BookingPort? bookingPort,
  CouponPort? couponPort,
  ReceiptPrinterPort? receiptPrinterPort,
  WalRepositoryPort? walRepository,
  HardwareProfile? hardwareProfile,
  LanguageSession? languageSession,
}) {
  final tenantProfile = tenant.profile;
  Future<void> printBookingCheckInReceipt(Booking booking) async {
    if (receiptPrinterPort == null) {
      return;
    }
    final config = walRepository != null ? await walRepository.getTerminalConfig() : null;
    final lines = ReceiptPrintFormatter.formatBookingCheckInLines(
      strings: PosStrings.forLanguage(languageSession?.language ?? AppLanguage.fallback).receipt,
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

  final isCartTableEnabled = tenantProfile.enabledCapabilities.contains('cart_table');
  final cartTable = CartTableBloc(
    tablePort: isCartTableEnabled && bffDio != null
        ? CartTableBffAdapter(dio: bffDio, tenantId: tenantProfile.id)
        : null,
  );
  if (isCartTableEnabled) {
    cartTable.add(const CartTableLoadRequested());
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
    const ProductCardCapability(),
    const CartItemsListCapability(),
    CartTableCapability(table: cartTable),
    const EdcCardRailCapability(),
    const QrisRailCapability(),
    const VirtualAccountRailCapability(),
    const CashRailCapability(),
  ];

  final tenantCapabilities = tenant.registerCapabilities(
    locator: locator ?? GetIt.instance,
    storeSettings: storeSettings,
    bffDio: bffDio,
  );

  final registry = CapabilityRegistry.fromCapabilities(<PosCapability>[
    ...defaultCapabilities,
    ...tenantCapabilities,
  ]);

  return registry.resolveActiveCapabilities(
    enabledIds: tenantProfile.enabledCapabilities,
    allowSplitPayment: tenantProfile.allowSplitPayment,
    allowResellerSales: tenantProfile.allowResellerSales,
  );
}

void registerSharedDependencies(
  GetIt sl, {
  required PosDatabase database,
  required DualClock clock,
  required WalRepositoryPort walRepository,
  required LanguageSession languageSession,
}) {
  sl
    ..registerSingleton<PosDatabase>(database)
    ..registerSingleton<DualClock>(clock)
    ..registerSingleton<WalRepositoryPort>(walRepository)
    ..registerSingleton<OrderReversalPort>(OrderReversalDao(database))
    ..registerSingleton<SessionContext>(SessionContext(walRepository: walRepository))
    ..registerSingleton<HeldOrderRepositoryPort>(HeldOrderDao(database))
    ..registerSingleton<IdempotencyGuard>(IdempotencyGuard(clock: clock))
    ..registerSingleton<LedgerJournalEngine>(const LedgerJournalEngine())
    ..registerSingleton<PaymentNavGuard>(PaymentNavGuard())
    ..registerSingleton<PinAttemptLog>(PinAttemptLog())
    ..registerSingleton<LanguageSession>(languageSession);
}
