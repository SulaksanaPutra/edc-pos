import 'package:pos/core/capabilities/pos_tenant_module.dart';
import 'package:pos/tenants/default/default_module.dart';
import 'package:pos/tenants/lumina/lumina_module.dart';

final class TenantResolver {
  const TenantResolver._();

  static const String activeTenantId = String.fromEnvironment('TENANT_ID', defaultValue: 'default');

  static final Map<String, PosTenantModule> _tenants = <String, PosTenantModule>{
    DefaultModule.instance.profile.id: DefaultModule.instance,
    LuminaModule.instance.profile.id: LuminaModule.instance,
  };

  static PosTenantModule resolve({String? tenantId}) {
    final targetId = (tenantId ?? activeTenantId).trim();
    return _tenants[targetId] ?? DefaultModule.instance;
  }
}
