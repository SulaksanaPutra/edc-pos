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
import 'package:pos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:pos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:pos/adapters/gateway/system_dual_clock_adapter.dart';
import 'package:pos/adapters/printer/remote_http_printer_adapter.dart';
import 'package:pos/adapters/security/simulated_attestation_adapter.dart';
import 'package:pos/adapters/security/staging_process_lifecycle_adapter.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/payment_rail_capability.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/features/payment_execution/application/cash_rail_capability.dart';
import 'package:pos/features/payment_execution/application/edc_card_rail_capability.dart';
import 'package:pos/features/payment_execution/application/qris_rail_capability.dart';
import 'package:pos/features/payment_execution/application/virtual_account_rail_capability.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/digital_receipt_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/process_lifecycle_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/self_checkout_session_port.dart';
import 'package:pos/tenants/tenant_profile_resolver.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

Future<GetIt> registerStagingDependencies({
  GetIt? locator,
  PosDatabase? databaseOverride,
  Dio? bffDioOverride,
  Dio? hardwareSimDioOverride,
  DualClock? clockOverride,
  FaultInjectionRegistry? faultRegistryOverride,
  HardwareProfile? hardwareProfileOverride,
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
  final tenantProfile = TenantProfileResolver.resolve();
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
  const capabilityRegistry = CapabilityRegistry(
    paymentRails: <String, PaymentRailCapability>{
      'rail_edc_card': EdcCardRailCapability(),
      'rail_qris': QrisRailCapability(),
      'rail_virtual_account': VirtualAccountRailCapability(),
      'rail_cash': CashRailCapability(),
    },
  );
  final activeCapabilities = ActiveTenantCapabilities(
    enabledRegisterCapabilities: tenantProfile.enabledRegisterCapabilities.toSet(),
    enabledPaymentRails: capabilityRegistry.resolvePaymentRails(tenantProfile.enabledPaymentRails),
    allowSplitPayment: tenantProfile.allowSplitPayment,
  );
  sl
    ..registerSingleton<HardwareProfile>(hardwareProfile)
    ..registerSingleton<ActiveTenantCapabilities>(activeCapabilities)
    ..registerSingleton<BffSyncAdapter>(syncAdapter)
    ..registerSingleton<MasterDataSyncPort>(syncAdapter)
    ..registerSingleton<SelfCheckoutSessionPort>(SelfCheckoutBffAdapter(clock: clock, dio: bffDio))
    ..registerSingleton<CouponPort>(CouponBffAdapter(dio: bffDio, sessionDio: hardwareSimDio))
    ..registerSingleton<BookingPort>(BookingBffAdapter(dio: bffDio, sessionDio: hardwareSimDio))
    ..registerSingleton<DigitalReceiptPort>(DigitalReceiptBffAdapter(dio: bffDio));

  registerSharedDependencies(sl, database: database, clock: clock, walRepository: walRepository);

  sl
    ..registerSingleton<FaultInjectionRegistry>(faultRegistry)
    ..registerSingleton<PaymentGatewayPort>(CloudBffGatewayAdapter(dio: bffDio, clock: clock))
    ..registerSingleton<EdcDriverPort>(RemoteHttpEdcAdapter(dio: hardwareSimDio))
    ..registerSingleton<ReceiptPrinterPort>(RemoteHttpPrinterAdapter(dio: hardwareSimDio))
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
