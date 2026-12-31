import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final classRx = RegExp(
    r'^((?:(?:abstract|final|sealed|base|interface)\s+)*)class\s+(\w+)',
    multiLine: true,
  );

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.contains('/application/')) {
      continue;
    }
    final source = file.readAsStringSync();
    for (final m in classRx.allMatches(source)) {
      final modifiers = m.group(1)!;
      if (modifiers.contains('final') ||
          modifiers.contains('sealed') ||
          modifiers.contains('interface')) {
        continue;
      }
      violations.add(
        GateViolation(
          ruleId: 'STY-22',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'Application class ${m.group(2)} must be declared final class.',
        ),
      );
    }
  }

  finishGate('STY-22', violations);
}
