import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/edc/remote_http_edc_adapter.dart';
import 'package:pos/adapters/gateway/bff_sync_adapter.dart';
import 'package:pos/adapters/gateway/booking_bff_adapter.dart';
import 'package:pos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:pos/adapters/gateway/coupon_bff_adapter.dart';
import 'package:pos/adapters/gateway/digital_receipt_bff_adapter.dart';
import 'package:pos/adapters/gateway/reseller_bff_adapter.dart';
import 'package:pos/adapters/gateway/reseller_booking_bff_adapter.dart';
import 'package:pos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:pos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:pos/adapters/gateway/system_dual_clock_adapter.dart';
import 'package:pos/adapters/printer/remote_http_printer_adapter.dart';
import 'package:pos/adapters/security/secure_language_preference_adapter.dart';
import 'package:pos/adapters/security/simulated_attestation_adapter.dart';
import 'package:pos/adapters/security/staging_process_lifecycle_adapter.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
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

Future<GetIt> registerStagingDependencies({
  GetIt? locator,
  PosTenantModule? tenant,
  PosDatabase? databaseOverride,
  Dio? bffDioOverride,
  Dio? hardwareSimDioOverride,
  DualClock? clockOverride,
  FaultInjectionRegistry? faultRegistryOverride,
  HardwareProfile? hardwareProfileOverride,
  LanguagePreferencePort? languagePreferenceOverride,
  bool resetExisting = false,
  bool deferInitialSync = false,
}) async {
  final sl = locator ?? GetIt.instance;
  if (resetExisting) {
    await sl.reset();
  }

  final hardwareProfile = hardwareProfileOverride ?? HardwareProfile.fromEnvironment();
  final faultRegistry = faultRegistryOverride ?? FaultInjectionRegistry();
  final clock = clockOverride ?? SystemDualClock();
  if (databaseOverride == null) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
  final database = databaseOverride ?? PosDatabase(NativeDatabase.memory());
  final walRepository = WalDao(database);

  const rawBffUrl = String.fromEnvironment('BFF_BASE_URL');
  const rawHardwareSimUrl = String.fromEnvironment('HARDWARE_SIM_URL');
  const defaultLocalSimUrl = 'http://localhost:3002';
  final activeTenant = tenant ?? TenantResolver.resolve();
  final tenantProfile = activeTenant.profile;
  final resolvedBffUrl = rawBffUrl.isEmpty ? defaultLocalSimUrl : rawBffUrl;
  final resolvedHardwareUrl = rawHardwareSimUrl.isEmpty ? resolvedBffUrl : rawHardwareSimUrl;

  final bffDio =
      bffDioOverride ??
      (Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 5),
          headers: <String, dynamic>{'X-Tenant-Id': tenantProfile.id},
        ),
      )..options.baseUrl = resolvedBffUrl);

  final hardwareSimDio =
      hardwareSimDioOverride ??
      (Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 5),
        ),
      )..options.baseUrl = resolvedHardwareUrl);

  final syncAdapter = BffSyncAdapter(dio: bffDio, database: database, clock: clock);
  if (!deferInitialSync && (rawBffUrl.isNotEmpty || bffDioOverride != null)) {
    await syncAdapter.syncMasterData();
  }
  final couponAdapter = CouponBffAdapter(
    dio: bffDio,
    storeSettings: walRepository,
    sessionDio: hardwareSimDio,
  );
  final bookingAdapter = BookingBffAdapter(
    dio: bffDio,
    storeSettings: walRepository,
    sessionDio: hardwareSimDio,
  );
  final printerAdapter = RemoteHttpPrinterAdapter(dio: hardwareSimDio);
  final languageSession = LanguageSession(
    preferences: languagePreferenceOverride ?? const SecureLanguagePreferenceAdapter(),
  );
  final activeCapabilities = buildActiveTenantCapabilities(
    tenant: activeTenant,
    locator: sl,
    bffDio: bffDio,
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
      SelfCheckoutBffAdapter(clock: clock, dio: bffDio, storeSettings: walRepository),
    )
    ..registerSingleton<ResellerAccountPort>(
      ResellerBffAdapter(dio: bffDio, database: database, storeSettings: walRepository),
    )
    ..registerSingleton<CouponPort>(couponAdapter)
    ..registerSingleton<BookingPort>(bookingAdapter)
    ..registerSingleton<BookingCheckInPort>(
      activeTenant.createBookingCheckInPort(bffDio: bffDio, storeSettings: walRepository) ??
          bookingAdapter,
    )
    ..registerSingleton<DigitalReceiptPort>(DigitalReceiptBffAdapter(dio: bffDio));

  registerSharedDependencies(
    sl,
    database: database,
    clock: clock,
    walRepository: walRepository,
    languageSession: languageSession,
  );

  sl
    ..registerSingleton<FaultInjectionRegistry>(faultRegistry)
    ..registerSingleton<ResellerBookingPort>(
      ResellerBookingBffAdapter(
        dio: bffDio,
        database: database,
        walRepository: walRepository,
        orderItems: sl<HeldOrderRepositoryPort>(),
      ),
    )
    ..registerSingleton<PaymentGatewayPort>(
      CloudBffGatewayAdapter(dio: bffDio, storeSettings: walRepository, clock: clock),
    )
    ..registerSingleton<EdcDriverPort>(
      RemoteHttpEdcAdapter(dio: hardwareSimDio, storeSettings: walRepository),
    )
    ..registerSingleton<ReceiptPrinterPort>(printerAdapter)
    ..registerSingleton<AttestationPort>(
      SimulatedAttestationAdapter(faultRegistry: faultRegistry, clock: clock),
    )
    ..registerSingleton<ConnectivityPort>(SimulatedConnectivityAdapter())
    ..registerSingleton<ProcessLifecyclePort>(StagingProcessLifecycleAdapter())
    ..registerSingleton<PinHashVerifier>((operator, pin) {
      if (operator.pinHash.startsWith('sha256:staff_demo') ||
          operator.pinHash.startsWith('sha256:cashier_demo') ||
          operator.pinHash.startsWith('sha256:supervisor_demo')) {
        return pin == '123456';
      }
      return defaultVerifyPinHash(operator, pin);
    });

  return sl;
}
