import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:pos/adapters/edc/platform_channel_edc_adapter.dart';
import 'package:pos/adapters/gateway/bff_sync_adapter.dart';
import 'package:pos/adapters/gateway/booking_bff_adapter.dart';
import 'package:pos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:pos/adapters/gateway/coupon_bff_adapter.dart';
import 'package:pos/adapters/gateway/digital_receipt_bff_adapter.dart';
import 'package:pos/adapters/gateway/platform_connectivity_adapter.dart';
import 'package:pos/adapters/gateway/reseller_bff_adapter.dart';
import 'package:pos/adapters/gateway/reseller_booking_bff_adapter.dart';
import 'package:pos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:pos/adapters/gateway/system_dual_clock_adapter.dart';
import 'package:pos/adapters/printer/esc_pos_printer_adapter.dart';
import 'package:pos/adapters/security/platform_attestation_adapter.dart';
import 'package:pos/adapters/security/production_process_lifecycle_adapter.dart';
import 'package:pos/adapters/security/secure_language_preference_adapter.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/digital_receipt_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/language_preference_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/process_lifecycle_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/reseller_account_port.dart';
import 'package:pos/ports/reseller_booking_port.dart';
import 'package:pos/ports/self_checkout_session_port.dart';
import 'package:pos/tenants/tenant_resolver.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

Future<GetIt> registerProductionDependencies({
  GetIt? locator,
  PosTenantModule? tenant,
  PosDatabase? databaseOverride,
  Dio? dioOverride,
  DualClock? clockOverride,
  HardwareProfile? hardwareProfileOverride,
  String databasePath = 'pos_production.sqlite',
  LanguagePreferencePort? languagePreferenceOverride,
  bool resetExisting = false,
  bool deferInitialSync = false,
}) async {
  final sl = locator ?? GetIt.instance;
  if (resetExisting) {
    await sl.reset();
  }

  final hardwareProfile = hardwareProfileOverride ?? HardwareProfile.fromEnvironment();
  final clock = clockOverride ?? SystemDualClock();
  if (databaseOverride == null) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
  final database =
      databaseOverride ??
      PosDatabase(
        NativeDatabase.createInBackground(File(databasePath)),
        keyStore: SqlCipherKeyStore(),
      );
  final walRepository = WalDao(database);
  const bffBaseUrl = String.fromEnvironment('BFF_BASE_URL');
  final activeTenant = tenant ?? TenantResolver.resolve();
  final tenantProfile = activeTenant.profile;
  final dio =
      dioOverride ??
      (Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 5),
          headers: <String, dynamic>{'X-Tenant-Id': tenantProfile.id},
        ),
      )..options.baseUrl = bffBaseUrl);
  final syncAdapter = BffSyncAdapter(dio: dio, database: database, clock: clock);
  if (!deferInitialSync && bffBaseUrl.isNotEmpty) {
    await syncAdapter.syncMasterData();
  }
  final couponAdapter = CouponBffAdapter(dio: dio, storeSettings: walRepository);
  final bookingAdapter = BookingBffAdapter(dio: dio, storeSettings: walRepository);
  final printerAdapter = EscPosPrinterAdapter();
  final languageSession = LanguageSession(
    preferences: languagePreferenceOverride ?? const SecureLanguagePreferenceAdapter(),
  );
  final activeCapabilities = buildActiveTenantCapabilities(
    tenant: activeTenant,
    locator: sl,
    bffDio: dio,
    bookingPort: bookingAdapter,
    couponPort: couponAdapter,
    receiptPrinterPort: printerAdapter,
    walRepository: walRepository,
    storeSettings: walRepository,
    hardwareProfile: hardwareProfile,
    languageSession: languageSession,
  );
  sl
    ..registerSingleton<HardwareProfile>(hardwareProfile)
    ..registerSingleton<ActiveTenantCapabilities>(activeCapabilities)
    ..registerSingleton<MasterDataSyncPort>(syncAdapter)
    ..registerSingleton<SelfCheckoutSessionPort>(
      SelfCheckoutBffAdapter(clock: clock, dio: dio, storeSettings: walRepository),
    )
    ..registerSingleton<ResellerAccountPort>(
      ResellerBffAdapter(dio: dio, database: database, storeSettings: walRepository),
    )
    ..registerSingleton<CouponPort>(couponAdapter)
    ..registerSingleton<BookingPort>(bookingAdapter)
    ..registerSingleton<BookingCheckInPort>(
      activeTenant.createBookingCheckInPort(bffDio: dio, storeSettings: walRepository) ??
          bookingAdapter,
    )
    ..registerSingleton<DigitalReceiptPort>(DigitalReceiptBffAdapter(dio: dio));

  registerSharedDependencies(
    sl,
    database: database,
    clock: clock,
    walRepository: walRepository,
    languageSession: languageSession,
  );

  sl
    ..registerSingleton<ResellerBookingPort>(
      ResellerBookingBffAdapter(
        dio: dio,
        database: database,
        walRepository: walRepository,
        orderItems: sl<HeldOrderRepositoryPort>(),
      ),
    )
    ..registerSingleton<PaymentGatewayPort>(
      CloudBffGatewayAdapter(dio: dio, storeSettings: walRepository, clock: clock),
    )
    ..registerSingleton<EdcDriverPort>(PlatformChannelEdcAdapter(storeSettings: walRepository))
    ..registerSingleton<ReceiptPrinterPort>(printerAdapter)
    ..registerSingleton<AttestationPort>(PlatformAttestationAdapter())
    ..registerSingleton<ConnectivityPort>(PlatformConnectivityAdapter())
    ..registerSingleton<ProcessLifecyclePort>(const ProductionProcessLifecycleAdapter());

  return sl;
}
