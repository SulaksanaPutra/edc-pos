import 'dart:io';

import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/sqlcipher_key_store_adapter.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/adapters/edc/platform_channel_edc_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/bff_sync_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/platform_connectivity_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/system_dual_clock_adapter.dart';
import 'package:aegistill_mpos/adapters/printer/esc_pos_printer_adapter.dart';
import 'package:aegistill_mpos/adapters/security/platform_attestation_adapter.dart';
import 'package:aegistill_mpos/core/di/shared_di_registrar.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';
import 'package:aegistill_mpos/ports/connectivity_port.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/master_data_sync_port.dart';
import 'package:aegistill_mpos/ports/payment_gateway_port.dart';
import 'package:aegistill_mpos/ports/process_lifecycle_port.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:aegistill_mpos/ports/self_checkout_session_port.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:get_it/get_it.dart';
import 'package:sqlcipher_flutter_libs/sqlcipher_flutter_libs.dart';
import 'package:sqlite3/open.dart';

/// Production process lifecycle adapter delegating termination to the platform.
class ProductionProcessLifecycleAdapter implements ProcessLifecyclePort {
  const ProductionProcessLifecycleAdapter();

  @override
  Future<void> triggerCrashAndRestart() async {
    await SystemNavigator.pop();
  }
}

/// Registers exclusively production adapters and domain services in [GetIt].
///
/// Contains zero transitive references to `chaos_console` or `Simulated*`/`Mock*`
/// adapters (SEC-01).
Future<GetIt> registerProductionDependencies({
  GetIt? locator,
  AegisDatabase? databaseOverride,
  Dio? dioOverride,
  DualClock? clockOverride,
  String databasePath = 'aegistill_production.sqlite',
  bool resetExisting = false,
  bool deferInitialSync = false,
}) async {
  final sl = locator ?? GetIt.instance;
  if (resetExisting) {
    await sl.reset();
  }

  final clock = clockOverride ?? SystemDualClock();
  if (databaseOverride == null) {
    open.overrideFor(OperatingSystem.android, openCipherOnAndroid);
  }
  final database =
      databaseOverride ??
      AegisDatabase(
        NativeDatabase.createInBackground(File(databasePath)),
        keyStore: SqlCipherKeyStore(),
      );
  final walRepository = WalRepositoryImpl(database);
  const bffBaseUrl = String.fromEnvironment('BFF_BASE_URL');
  final dio =
      dioOverride ??
      (Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 3),
          receiveTimeout: const Duration(seconds: 5),
        ),
      )..options.baseUrl = bffBaseUrl);
  final syncAdapter = BffSyncAdapter(
    dio: bffBaseUrl.isNotEmpty ? dio : null,
    database: database,
    clock: clock,
  );
  if (!deferInitialSync && bffBaseUrl.isNotEmpty) {
    await syncAdapter.syncMasterData();
  }
  sl
    ..registerSingleton<BffSyncAdapter>(syncAdapter)
    ..registerSingleton<MasterDataSyncPort>(syncAdapter)
    ..registerSingleton<SelfCheckoutSessionPort>(
      SelfCheckoutBffAdapter(
        walRepository: walRepository,
        clock: clock,
        dio: bffBaseUrl.isNotEmpty ? dio : null,
      ),
    );

  registerSharedDependencies(sl, database: database, clock: clock, walRepository: walRepository);

  sl
    ..registerSingleton<PaymentGatewayPort>(CloudBffGatewayAdapter(dio: dio, clock: clock))
    ..registerSingleton<EdcDriverPort>(PlatformChannelEdcAdapter())
    ..registerSingleton<ReceiptPrinterPort>(EscPosPrinterAdapter())
    ..registerSingleton<AttestationPort>(PlatformAttestationAdapter())
    ..registerSingleton<ConnectivityPort>(PlatformConnectivityAdapter())
    ..registerSingleton<ProcessLifecyclePort>(const ProductionProcessLifecycleAdapter());

  return sl;
}
