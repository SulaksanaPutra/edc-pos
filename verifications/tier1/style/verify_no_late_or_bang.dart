import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/features')];
  final violations = <GateViolation>[];
  final lateRx = RegExp(r'\blate\s+(?:final\s+)?[a-zA-Z_]');
  final bangRx = RegExp(r'[a-zA-Z0-9_\)\]]\s*!(?!=)');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      final noStrings = lines[i].replaceAll(
        RegExp(
          r"'[^']*'"
          r'|"[^"]*"',
        ),
        '""',
      );
      if (lateRx.hasMatch(noStrings)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-07',
            file: rel,
            line: i + 1,
            message:
                'Keyword "late" is forbidden in domain/features (initialize via constructor or nullable type)',
          ),
        );
      }
      if (bangRx.hasMatch(noStrings)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-07',
            file: rel,
            line: i + 1,
            message:
                'Null-assertion bang operator (!) is forbidden (use pattern matching or ?? fallback)',
          ),
        );
      }
    }
  }

  finishGate('STY-07', violations);
}
