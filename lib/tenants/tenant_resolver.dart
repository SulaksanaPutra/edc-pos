import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/tenants/default/default_module.dart';
import 'package:pos/tenants/lumina/lumina_module.dart';
import 'package:pos/tenants/senja/senja_module.dart';

abstract final class TenantResolver {
  static const String activeTenantId = String.fromEnvironment('TENANT_ID');

  static final Map<String, PosTenantModule> _tenants = <String, PosTenantModule>{
    DefaultModule.instance.profile.id: DefaultModule.instance,
    LuminaModule.instance.profile.id: LuminaModule.instance,
    SenjaModule.instance.profile.id: SenjaModule.instance,
  };

  static List<PosTenantModule> get registeredModules =>
      List<PosTenantModule>.unmodifiable(_tenants.values);

  static PosTenantModule? tryResolve({String? tenantId}) =>
      _tenants[(tenantId ?? activeTenantId).trim()];

  static PosTenantModule resolve({String? tenantId}) {
    final targetId = (tenantId ?? activeTenantId).trim();
    if (targetId.isEmpty) {
      throw StateError(
        'TENANT_ID must not be empty. Registered tenants: ${_tenants.keys.join(', ')}',
      );
    }
    final module = _tenants[targetId];
    if (module == null) {
      throw StateError(
        'Unknown TENANT_ID "$targetId". Registered tenants: ${_tenants.keys.join(', ')}',
      );
    }
    return module;
  }
}
