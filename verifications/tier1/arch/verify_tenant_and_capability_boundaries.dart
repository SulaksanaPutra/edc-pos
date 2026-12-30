import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final violations = <GateViolation>[];
  final hasCapabilityRx = RegExp(r'\bhasCapability\s*\(');
  final registerCapabilityFlagRx = RegExp(r'\b(showCouponBar|allowHoldOrders|allowCustomKeypad)\b');
  const bannedRoutingRegisterModalImports = <String>[
    'lib/features/register/presentation/widgets/booking_lookup_modal.dart',
    'lib/features/register/presentation/widgets/coupon_redeem_modal.dart',
    'lib/features/register/presentation/widgets/custom_amount_keypad_pane.dart',
    'lib/features/register/presentation/widgets/held_orders_drawer.dart',
    'lib/features/register/presentation/widgets/hold_order_modal.dart',
    'lib/features/register/presentation/widgets/sku_scanner_modal.dart',
  ];

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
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
        if (target != null && bannedRoutingRegisterModalImports.contains(target)) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-14',
              file: rel,
              line: imp.line,
              message:
                  'Routing must not import optional register capability widget directly (${imp.uri}). Inject it through CapabilityRegistry instead.',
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

    if (rel.startsWith('lib/tenants/')) {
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
                  'Tenant layer must remain a thin manifest and must not import adapters or feature BLoCs (${imp.uri}).',
            ),
          );
        }
      }
    }
  }

  finishGate('ARCH-14', violations);
}
