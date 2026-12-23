import '../lib/gate_utils.dart';

/// ARCH-02: Zero Flutter, Drift, Dio, dart:io, DI, prefs, or Adapter imports
/// inside lib/domain/ or lib/ports/.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final files = [
    ...listDartFiles(root, 'lib/domain'),
    ...listDartFiles(root, 'lib/ports'),
  ];
  final violations = <GateViolation>[];
  final forbiddenPackages = [
    'dart:io',
    'package:flutter/',
    'package:drift/',
    'package:dio/',
    'package:flutter_bloc/',
    'package:get_it/',
    'package:shared_preferences/',
  ];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    for (final imp in extractImportDirectives(file.readAsStringSync())) {
      for (final prefix in forbiddenPackages) {
        if (imp.uri.startsWith(prefix)) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-02',
              file: rel,
              line: imp.line,
              message:
                  'Pure domain/ports layer cannot import $prefix (${imp.uri})',
            ),
          );
        }
      }
      final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      if (target != null &&
          (target.startsWith('lib/adapters/') ||
              target.startsWith('lib/features/') ||
              target.startsWith('lib/core/ui/') ||
              target.startsWith('lib/app/'))) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-02',
            file: rel,
            line: imp.line,
            message: 'Pure domain/ports layer cannot import $target',
          ),
        );
      }
    }
  }

  finishGate('ARCH-02', violations);
}
