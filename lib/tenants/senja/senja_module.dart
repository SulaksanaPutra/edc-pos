import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';
import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/store_settings_port.dart';
import 'package:pos/tenants/senja/features/register/capabilities/senja_product_card_capability.dart';
import 'package:pos/tenants/senja/senja_profile.dart';

final class SenjaModule implements PosTenantModule {
  const SenjaModule();

  static const SenjaModule instance = SenjaModule();

  @override
  PosTenantProfile get profile => SenjaProfile.profile;

  @override
  List<PosCapability> registerCapabilities({
    required GetIt locator,
    required StoreSettingsPort storeSettings,
    Dio? bffDio,
  }) => const <PosCapability>[SenjaProductCardCapability()];

  @override
  BookingCheckInPort? createBookingCheckInPort({
    required Dio bffDio,
    required StoreSettingsPort storeSettings,
  }) => null;
}
