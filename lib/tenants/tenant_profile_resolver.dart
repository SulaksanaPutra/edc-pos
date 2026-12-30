import 'package:pos/tenants/pos_tenant_profile.dart';
import 'package:pos/tenants/retail_default/retail_default_profile.dart';
import 'package:pos/tenants/salon_booking/salon_booking_profile.dart';

final class TenantProfileResolver {
  const TenantProfileResolver._();

  static const String _envTenantId = String.fromEnvironment(
    'TENANT_ID',
    defaultValue: 'retail_default',
  );

  static final Map<String, PosTenantProfile> _profiles = <String, PosTenantProfile>{
    RetailDefaultProfile.profile.id: RetailDefaultProfile.profile,
    SalonBookingProfile.profile.id: SalonBookingProfile.profile,
  };

  static PosTenantProfile resolve({String? tenantId}) {
    final targetId = (tenantId ?? _envTenantId).trim();
    return _profiles[targetId] ?? RetailDefaultProfile.profile;
  }

  static List<PosTenantProfile> get all => _profiles.values.toList(growable: false);
}
