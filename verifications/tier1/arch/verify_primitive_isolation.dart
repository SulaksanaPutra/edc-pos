import '../lib/gate_utils.dart';

const Set<String> _allowedPackages = <String>{
  'flutter',
  'lucide_icons_flutter',
  'meta',
  'not_static_icons',
  'qr_flutter',
};

const List<String> _allowedLayers = <String>[
  'lib/core/constants/',
  'lib/core/copy/',
  'lib/core/theme/',
  'lib/core/ui/',
  'lib/core/utils/',
  'lib/domain/enums/',
  'lib/domain/financial/money_formatter.dart',
  'lib/domain/value_objects/',
];

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final violations = <GateViolation>[];

  for (final file in listDartFiles(root, 'lib/core/ui/primitives')) {
    final rel = toRelativePath(root, file.path);
    for (final imp in extractImportDirectives(file.readAsStringSync())) {
      final local = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      final isAllowed = local != null
          ? _allowedLayers.any(local.startsWith)
          : (imp.uri.startsWith('dart:') && imp.uri != 'dart:io') ||
                _allowedPackages.any((name) => imp.uri.startsWith('package:$name/'));
      if (isAllowed) continue;
      violations.add(
        GateViolation(
          ruleId: 'ARCH-03',
          file: rel,
          line: imp.line,
          message:
              'Core UI primitive must stay stateless/decoupled; forbidden import '
              '${local ?? imp.uri}',
        ),
      );
    }
  }

  finishGate('ARCH-03', violations);
}
