import 'dart:io';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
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
import 'package:pos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:pos/adapters/gateway/system_dual_clock_adapter.dart';
import 'package:pos/adapters/printer/esc_pos_printer_adapter.dart';
import 'package:pos/adapters/security/platform_attestation_adapter.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/capability_registry.dart';
import 'package:pos/core/capabilities/payment_rail_capability.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/core/time/dual_clock.dart';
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

class ProductionProcessLifecycleAdapter implements ProcessLifecyclePort {
  const ProductionProcessLifecycleAdapter();

  @override
  Future<void> triggerCrashAndRestart() async {
    await SystemNavigator.pop();
  }
}

Future<GetIt> registerProductionDependencies({
  GetIt? locator,
  PosDatabase? databaseOverride,
  Dio? dioOverride,
  DualClock? clockOverride,
  HardwareProfile? hardwareProfileOverride,
  String databasePath = 'pos_production.sqlite',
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
  final tenantProfile = TenantProfileResolver.resolve();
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
    ..registerSingleton<SelfCheckoutSessionPort>(SelfCheckoutBffAdapter(clock: clock, dio: dio))
    ..registerSingleton<CouponPort>(CouponBffAdapter(dio: dio))
    ..registerSingleton<BookingPort>(BookingBffAdapter(dio: dio))
    ..registerSingleton<DigitalReceiptPort>(DigitalReceiptBffAdapter(dio: dio));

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
