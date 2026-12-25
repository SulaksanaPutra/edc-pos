import '../lib/gate_utils.dart';

/// ARCH-03: lib/core/ui/primitives/ must not import features, adapters, ports, flutter_bloc, or get_it.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final pkg = detectPackageName(root);
  final files = listDartFiles(root, 'lib/core/ui/primitives');
  final violations = <GateViolation>[];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    for (final imp in extractImportDirectives(file.readAsStringSync())) {
      if (imp.uri.startsWith('package:flutter_bloc/') || imp.uri.startsWith('package:get_it/')) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-03',
            file: rel,
            line: imp.line,
            message: 'Core UI primitive must stay stateless/decoupled; forbidden import ${imp.uri}',
          ),
        );
      }
      final target = resolveLocalLibPath(rel, imp.uri, packageName: pkg);
      if (target != null &&
          (target.startsWith('lib/features/') ||
              target.startsWith('lib/adapters/') ||
              target.startsWith('lib/ports/'))) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-03',
            file: rel,
            line: imp.line,
            message: 'Core UI primitive cannot import $target',
          ),
        );
      }
    }
  }

  finishGate('ARCH-03', violations);
}
