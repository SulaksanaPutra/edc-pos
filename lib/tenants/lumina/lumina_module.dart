import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/capabilities/contracts/pos_capability.dart';
import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/core/tenants/pos_tenant_profile.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/store_settings_port.dart';
import 'package:pos/tenants/lumina/adapters/gateway/lumina_booking_bff_adapter.dart';
import 'package:pos/tenants/lumina/features/register/capabilities/lumina_booking_lookup_capability.dart';
import 'package:pos/tenants/lumina/features/register/capabilities/lumina_product_card_capability.dart';
import 'package:pos/tenants/lumina/lumina_profile.dart';

final class LuminaModule implements PosTenantModule {
  const LuminaModule();

  static const LuminaModule instance = LuminaModule();

  @override
  PosTenantProfile get profile => LuminaProfile.profile;

  @override
  List<PosCapability> registerCapabilities({
    required GetIt locator,
    required StoreSettingsPort storeSettings,
    Dio? bffDio,
  }) {
    final bookingPort = bffDio != null
        ? LuminaBookingBffAdapter(dio: bffDio, storeSettings: storeSettings)
        : null;
    return <PosCapability>[
      LuminaBookingLookupCapability(bookingPort: bookingPort),
      const LuminaProductCardCapability(),
    ];
  }

  @override
  BookingCheckInPort createBookingCheckInPort({
    required Dio bffDio,
    required StoreSettingsPort storeSettings,
  }) => LuminaBookingBffAdapter(dio: bffDio, storeSettings: storeSettings);
}
