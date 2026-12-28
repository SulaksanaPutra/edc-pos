import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/wal_repository_adapter.dart';
import 'package:pos/adapters/edc/simulated_hal_edc_adapter.dart';
import 'package:pos/adapters/gateway/bff_sync_adapter.dart';
import 'package:pos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:pos/adapters/gateway/coupon_bff_adapter.dart';
import 'package:pos/adapters/gateway/sandbox_payment_gateway_adapter.dart';
import 'package:pos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:pos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:pos/adapters/printer/simulated_esc_pos_printer_adapter.dart';
import 'package:pos/adapters/security/simulated_attestation_adapter.dart';
import 'package:pos/adapters/security/staging_process_lifecycle_adapter.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/features/boot_shift/application/pin_hash_verifier.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/coupon_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/process_lifecycle_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/self_checkout_session_port.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

Future<GetIt> registerStagingDependencies({
  GetIt? locator,
  PosDatabase? databaseOverride,
  DualClock? clockOverride,
  FaultInjectionRegistry? faultRegistryOverride,
  Duration? edcStepDelayOverride,
  bool resetExisting = false,
  bool deferInitialSync = false,
}) async {
  final sl = locator ?? GetIt.instance;
  if (resetExisting) {
    await sl.reset();
  }

  final faultRegistry = faultRegistryOverride ?? FaultInjectionRegistry();
  final clock = clockOverride ?? FakeDualClock();
  const configuredEdcDelayMs = int.fromEnvironment('EDC_STEP_DELAY_MS', defaultValue: 900);
  final edcStepDelay =
      edcStepDelayOverride ??
      const Duration(milliseconds: configuredEdcDelayMs < 0 ? 0 : configuredEdcDelayMs);
  if (databaseOverride == null) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
  final database = databaseOverride ?? PosDatabase(NativeDatabase.memory());
  final walRepository = WalRepositoryImpl(database);

  const bffBaseUrl = String.fromEnvironment('BFF_BASE_URL');
  final bffDio = bffBaseUrl.isEmpty
      ? null
      : (Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 3),
            receiveTimeout: const Duration(seconds: 5),
          ),
        )..options.baseUrl = bffBaseUrl);

  final syncAdapter = BffSyncAdapter(dio: bffDio, database: database, clock: clock);
  if (!deferInitialSync && bffDio != null) {
    await syncAdapter.syncMasterData();
  }
  sl
    ..registerSingleton<BffSyncAdapter>(syncAdapter)
    ..registerSingleton<MasterDataSyncPort>(syncAdapter)
    ..registerSingleton<SelfCheckoutSessionPort>(
      SelfCheckoutBffAdapter(walRepository: walRepository, clock: clock, dio: bffDio),
    )
    ..registerSingleton<CouponPort>(CouponBffAdapter(dio: bffDio));

  registerSharedDependencies(sl, database: database, clock: clock, walRepository: walRepository);

  sl
    ..registerSingleton<FaultInjectionRegistry>(faultRegistry)
    ..registerSingleton<PaymentGatewayPort>(
      bffDio != null
          ? CloudBffGatewayAdapter(dio: bffDio, clock: clock)
          : SandboxPaymentGatewayAdapter(faultRegistry: faultRegistry, clock: clock),
    )
    ..registerSingleton<EdcDriverPort>(
      SimulatedHalEdcAdapter(faultRegistry: faultRegistry, stepDelay: edcStepDelay),
    )
    ..registerSingleton<ReceiptPrinterPort>(
      SimulatedEscPosPrinterAdapter(faultRegistry: faultRegistry),
    )
    ..registerSingleton<AttestationPort>(
      SimulatedAttestationAdapter(faultRegistry: faultRegistry, clock: clock),
    )
    ..registerSingleton<ConnectivityPort>(SimulatedConnectivityAdapter())
    ..registerSingleton<ProcessLifecyclePort>(StagingProcessLifecycleAdapter())
    ..registerSingleton<PinHashVerifier>((operator, pin) {
      if (operator.pinHash.startsWith('sha256:cashier_demo') ||
          operator.pinHash.startsWith('sha256:supervisor_demo')) {
        return pin == '123456';
      }
      return defaultVerifyPinHash(operator, pin);
    });

  return sl;
}
