import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final literalRx = RegExp(r'''['"]/[a-z][a-z0-9_-]*(?:/[a-z0-9_:-]+)*['"]''');

  for (final dir in const <String>['lib/core', 'lib/features', 'lib/tenants']) {
    for (final file in listDartFiles(root, dir)) {
      final rel = toRelativePath(root, file.path);
      if (rel == 'lib/core/routing/routes.dart' || rel.contains('/adapters/')) {
        continue;
      }
      final source = file.readAsStringSync();
      for (final m in literalRx.allMatches(source)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-19',
            file: rel,
            line: lineNumberAtOffset(source, m.start),
            message: 'Route path ${m.group(0)} must come from a Routes.* constant.',
          ),
        );
      }
    }
  }

  finishGate('ARCH-19', violations);
}
