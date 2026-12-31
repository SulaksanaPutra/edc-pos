import 'dart:io';

import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final violations = <GateViolation>[];
  final hasCapabilityRx = RegExp(r'\bhasCapability\s*\(');
  final registerCapabilityFlagRx = RegExp(
    r'\b((?:show|allow|enable|support)s?[A-Z]\w*(?:Bar|Drawer|Keypad|Lookup|Modal|Orders|Pane|Scanner|Sheet|Panel))\b',
  );
  final contextCallbackRx = RegExp(r'\b(on[A-Z]\w*)\b');
  const genericContextCallbacks = <String>{'onCheckoutRequested', 'onOrderNumberConsumed'};
  final splitProfileFieldRx = RegExp(
    r'\b(enabledRegisterCapabilities|enabledPaymentRails|[a-zA-Z0-9_]+Overrides)\b',
  );
  final unifiedEnabledCapsRx = RegExp(r'\benabledCapabilities\b');
  final implementsPosCapabilityRx = RegExp(r'\b(?:extends|implements)\s+PosCapability\b');
  final featureCapabilityDirRx = RegExp('^lib/features/[^/]+/capabilities/');
  final tenantCapabilityDirRx = RegExp('^lib/tenants/[^/]+/features/[^/]+/capabilities/');
  final tenantScopedFileRx = RegExp('^lib/tenants/([^/]+)/(.+)\$');
  final capabilityIdGetterRx = RegExp(r'''String\s+get\s+id\s*=>\s*['"]([a-z0-9_]+)['"]\s*;''');
  final featureApplicationDirRx = RegExp('^lib/features/[^/]+/application/');
  const registerWidgetsDir = 'lib/features/register/presentation/widgets/';
  const routingRegisterWidgets = <String>{
    '${registerWidgetsDir}calculation_details_popover.dart',
    '${registerWidgetsDir}cashier_session_popover.dart',
    '${registerWidgetsDir}register_workspace_tab_item.dart',
    '${registerWidgetsDir}self_checkout_assistance_modal.dart',
  };
  final capabilityWidgets = <String>{
    for (final file in listDartFiles(root, 'lib/features'))
      if (file.path.endsWith('_capability.dart'))
        for (final imp in extractImportDirectives(file.readAsStringSync()))
          if (resolveLocalLibPath(toRelativePath(root, file.path), imp.uri, packageName: pkg)
              case final target? when target.contains('/presentation/widgets/'))
            target,
  };

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final fileName = rel.split('/').last;
    final raw = file.readAsStringSync();
    final cleaned = stripDartCommentsPreservingLines(raw);
    final imports = extractImportDirectives(raw);

    final isCoreOrFeature =
        rel.startsWith('lib/domain/') ||
        rel.startsWith('lib/ports/') ||
        rel.startsWith('lib/adapters/') ||
        rel.startsWith('lib/features/') ||
        (rel.startsWith('lib/core/') && !rel.startsWith('lib/core/di/'));

    if (isCoreOrFeature) {
      for (final imp in imports) {
        final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
        if (target != null && target.startsWith('lib/tenants/')) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: imp.line,
              message:
                  'Core/feature layer must not import tenant profiles (${imp.uri}). Pass PosPalette, PosCopy, or capability slots instead.',
            ),
          );
        }
      }
    }

    if (rel.startsWith('lib/core/routing/') || rel.startsWith('lib/features/')) {
      for (final match in hasCapabilityRx.allMatches(cleaned)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: cleaned.substring(0, match.start).split('\n').length,
            message:
                'Do not branch on hasCapability(...) in routing or features. Resolve typed capability slots from ActiveTenantCapabilities via DI instead.',
          ),
        );
      }
    }

    if (rel.startsWith('lib/core/routing/')) {
      for (final imp in imports) {
        final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
        final isUnlistedRegisterWidget =
            target != null &&
            target.startsWith(registerWidgetsDir) &&
            !routingRegisterWidgets.contains(target);
        if (isUnlistedRegisterWidget || capabilityWidgets.contains(target)) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: imp.line,
              message:
                  'Routing must not import optional capability widget directly (${imp.uri}). Inject it through CapabilityRegistry instead.',
            ),
          );
        }
      }
    }

    if (rel.startsWith('lib/features/register/presentation/')) {
      for (final match in registerCapabilityFlagRx.allMatches(cleaned)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: cleaned.substring(0, match.start).split('\n').length,
            message:
                'Do not add feature-specific toggle flag "${match.group(1)}" in register presentation. Render DI-injected capability slots instead.',
          ),
        );
      }
    }

    if (fileName.endsWith('_capability.dart') && !rel.startsWith('lib/core/capabilities/')) {
      final inValidCapabilityDir =
          featureCapabilityDirRx.hasMatch(rel) || tenantCapabilityDirRx.hasMatch(rel);
      if (!inValidCapabilityDir) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: 1,
            message:
                'Capability implementations (*_capability.dart) must live inside lib/features/<feature>/capabilities/ or lib/tenants/<tenant>/features/<feature>/capabilities/.',
          ),
        );
      }
    }

    if (featureCapabilityDirRx.hasMatch(rel) || tenantCapabilityDirRx.hasMatch(rel)) {
      if (!fileName.endsWith('_capability.dart')) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: 1,
            message: 'Files in capabilities/ must end with _capability.dart.',
          ),
        );
      }
      final importsCoreCapability = imports.any((imp) {
        final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
        return target != null && target.startsWith('lib/core/capabilities/');
      });
      if (!importsCoreCapability) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: 1,
            message:
                'Capability implementation must import and implement a contract from lib/core/capabilities/.',
          ),
        );
      }
    }

    if (featureApplicationDirRx.hasMatch(rel)) {
      for (final imp in imports) {
        final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
        final isUiImport =
            imp.uri == 'package:flutter/material.dart' ||
            imp.uri == 'package:flutter/widgets.dart' ||
            (target != null &&
                (target.startsWith('lib/core/ui/') ||
                    target.contains('/presentation/widgets/') ||
                    target.contains('/presentation/screens/')));
        if (isUiImport) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: imp.line,
              message:
                  'lib/features/*/application/ must stay pure business/application logic and must not import UI widgets (${imp.uri}). Move UI slot bindings to capabilities/.',
            ),
          );
        }
      }
    }

    if (rel.startsWith('lib/core/capabilities/')) {
      for (final imp in imports) {
        final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
        if (target != null &&
            (target.startsWith('lib/features/') ||
                target.startsWith('lib/adapters/') ||
                target.startsWith('lib/tenants/') ||
                target.startsWith('lib/ports/'))) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: imp.line,
              message:
                  'Core capability contracts must remain pure UI/UX contracts and must not import features, adapters, ports, or tenants (${imp.uri}).',
            ),
          );
        }
      }

      if (rel.startsWith('lib/core/capabilities/contracts/') &&
          !fileName.endsWith('_capability.dart')) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: 1,
            message: 'Files in lib/core/capabilities/contracts/ must end with _capability.dart.',
          ),
        );
      }

      if (fileName.endsWith('_capability.dart') &&
          !rel.startsWith('lib/core/capabilities/contracts/')) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: 1,
            message:
                'Core capability contracts (*_capability.dart) must live inside lib/core/capabilities/contracts/.',
          ),
        );
      }

      if (fileName.endsWith('_capability.dart') &&
          fileName != 'pos_capability.dart' &&
          !implementsPosCapabilityRx.hasMatch(cleaned)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: 1,
            message:
                'Core capability interface "$fileName" must extend or implement PosCapability.',
          ),
        );
      }

      if (rel.startsWith('lib/core/capabilities/context/')) {
        for (final match in contextCallbackRx.allMatches(cleaned)) {
          if (genericContextCallbacks.contains(match.group(1))) continue;
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: cleaned.substring(0, match.start).split('\n').length,
              message:
                  'Capability context must not leak feature-specific callback "${match.group(1)}". Inject feature dependencies via DI and keep slot context generic UI/UX.',
            ),
          );
        }
      }
    }

    if (rel == 'lib/core/tenants/pos_tenant_profile.dart') {
      if (!unifiedEnabledCapsRx.hasMatch(cleaned)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: 1,
            message:
                'PosTenantProfile must declare a single unified "enabledCapabilities" list instead of split feature/rail lists.',
          ),
        );
      }
      for (final match in splitProfileFieldRx.allMatches(cleaned)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: cleaned.substring(0, match.start).split('\n').length,
            message:
                'PosTenantProfile must stay declarative (no "${match.group(1)}"). Use unified enabledCapabilities and bind overrides via PosTenantModule in DI.',
          ),
        );
      }
    }

    if (rel.startsWith('lib/tenants/') && fileName.endsWith('_profile.dart')) {
      for (final imp in imports) {
        final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
        if (target != null &&
            (target.startsWith('lib/core/capabilities/') ||
                target.startsWith('lib/features/') ||
                target.startsWith('lib/adapters/') ||
                (target.startsWith('lib/tenants/') &&
                    (target.contains('/capabilities/') || target.contains('/custom/'))))) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: imp.line,
              message:
                  'Tenant profile (*_profile.dart) must remain pure declarative config and must not import capabilities, features, adapters, or custom widgets (${imp.uri}). Bind overrides via PosTenantModule in DI.',
            ),
          );
        }
      }
    }

    if (rel.startsWith('lib/tenants/')) {
      final tenantMatch = tenantScopedFileRx.firstMatch(rel);
      if (tenantMatch != null) {
        final tenantId = tenantMatch.group(1);
        final tenantSubPath = tenantMatch.group(2);
        if (tenantId != null && tenantSubPath != null) {
          if (rel.contains('/custom/')) {
            violations.add(
              GateViolation(
                ruleId: 'ARCH-14',
                file: rel,
                line: 1,
                message:
                    'Do not use lib/tenants/$tenantId/custom/. Mirror lib/ structure under lib/tenants/$tenantId/features/<feature>/ instead.',
              ),
            );
          }
          if (!fileName.startsWith('${tenantId}_')) {
            violations.add(
              GateViolation(
                ruleId: 'ARCH-14',
                file: rel,
                line: 1,
                message:
                    'Files inside lib/tenants/$tenantId/ must start with "${tenantId}_" (found "$fileName").',
              ),
            );
          }
          const mirroredRoots = <String>['features/', 'ports/', 'adapters/', 'domain/'];
          final isMirroredSection = mirroredRoots.any(tenantSubPath.startsWith);
          if (isMirroredSection) {
            if (fileName.startsWith('${tenantId}_')) {
              final unprefixedFileName = fileName.substring('${tenantId}_'.length);
              final dirEnd = tenantSubPath.lastIndexOf('/');
              final tenantSectionDir = tenantSubPath.substring(0, dirEnd + 1);
              final mirroredRel = 'lib/$tenantSectionDir$unprefixedFileName';
              if (!File('$root/$mirroredRel').existsSync()) {
                violations.add(
                  GateViolation(
                    ruleId: 'ARCH-14',
                    file: rel,
                    line: 1,
                    message:
                        'Tenant file "$rel" must directly mirror an existing core file at "$mirroredRel" with the "${tenantId}_" filename prefix.',
                  ),
                );
              }
            }
            if (tenantCapabilityDirRx.hasMatch(rel) && fileName.endsWith('_capability.dart')) {
              final expectedId = fileName.substring(0, fileName.length - '_capability.dart'.length);
              final idMatch = capabilityIdGetterRx.firstMatch(raw);
              final actualId = idMatch?.group(1);
              if (actualId != expectedId) {
                violations.add(
                  GateViolation(
                    ruleId: 'ARCH-14',
                    file: rel,
                    line: idMatch == null ? 1 : lineNumberAtOffset(raw, idMatch.start),
                    message:
                        'Tenant capability id "$actualId" must match filename stem "$expectedId".',
                  ),
                );
              }
            }
          } else {
            final allowedRootFiles = <String>{
              '${tenantId}_profile.dart',
              '${tenantId}_module.dart',
            };
            if (!allowedRootFiles.contains(tenantSubPath)) {
              violations.add(
                GateViolation(
                  ruleId: 'ARCH-14',
                  file: rel,
                  line: 1,
                  message:
                      'Only ${tenantId}_profile.dart, ${tenantId}_module.dart, or mirrored files under features/, ports/, adapters/, or domain/ are allowed inside lib/tenants/$tenantId/.',
                ),
              );
            }
          }
        }
      }
      for (final imp in imports) {
        final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
        if (target != null &&
            (target.startsWith('lib/adapters/') ||
                (target.startsWith('lib/features/') && target.contains('/presentation/bloc/')))) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: imp.line,
              message:
                  'Tenant layer must not import shared adapters or feature BLoCs (${imp.uri}). Build self-contained tenant adapters/BLoCs inside lib/tenants/<tenant>/capabilities/ using injected Dio.',
            ),
          );
        }
      }
    }

    for (final imp in imports) {
      final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      if (target != null &&
          target.startsWith('lib/tenants/') &&
          target.endsWith('_module.dart') &&
          !rel.startsWith('lib/core/di/') &&
          rel != 'lib/tenants/tenant_resolver.dart') {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-14',
            file: rel,
            line: imp.line,
            message:
                'Tenant DI modules (*_module.dart) may only be imported from lib/core/di/ or tenant resolvers (${imp.uri}).',
          ),
        );
      }
    }
  }

  finishGate('ARCH-14', violations);
}
