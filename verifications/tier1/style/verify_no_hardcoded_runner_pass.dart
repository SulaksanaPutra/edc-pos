import '../lib/gate_utils.dart';

/// STY-11: Prevents chaos / verification `*_runner.dart` files from returning hardcoded
/// `const` result lists with static `passed: true` literals instead of executing real checks.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib'),
    ...listDartFiles(root, 'verifications'),
  ].where((f) => normalizePath(f.path).endsWith('_runner.dart')).toList();

  final violations = <GateViolation>[];
  final constListRx = RegExp(r'return\s+const\s*(?:<[^>]+>)?\s*\[');
  final staticPassRx = RegExp(r'passed\s*:\s*true');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    if (constListRx.hasMatch(cleaned) && staticPassRx.hasMatch(cleaned)) {
      final m = constListRx.firstMatch(cleaned);
      final lineNum = m == null ? 1 : cleaned.substring(0, m.start).split('\n').length;
      violations.add(
        GateViolation(
          ruleId: 'STY-11',
          file: rel,
          line: lineNum,
          message:
              'Runner returns a hardcoded `const` list with `passed: true` instead of executing real assertions.',
        ),
      );
    }
  }

  finishGate('STY-11', violations);
}
