import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/store_settings_port.dart';

abstract interface class PosTenantModule {
  PosTenantProfile get profile;

  List<PosCapability> registerCapabilities({
    required GetIt locator,
    required StoreSettingsPort storeSettings,
    Dio? bffDio,
  });

  BookingCheckInPort? createBookingCheckInPort({
    required Dio bffDio,
    required StoreSettingsPort storeSettings,
  });
}
