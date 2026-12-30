import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final violations = <GateViolation>[];

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final imports = extractImportDirectives(file.readAsStringSync());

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
