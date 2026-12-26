import '../lib/gate_utils.dart';

/// STY-07: Bans `late` variable declarations and postfix `!` null-assertion bang operators
/// in lib/domain/** and lib/features/** (eliminating LateInitializationError & Null check crashes).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/features')];
  final violations = <GateViolation>[];
  final lateRx = RegExp(r'\blate\s+(?:final\s+)?[a-zA-Z_]');
  // Matches identifier/closing-paren/bracket followed by `!` not followed by `=` (excludes `!=`)
  final bangRx = RegExp(r'[a-zA-Z0-9_\)\]]\s*!(?!=)');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      // Strip string literals on the line so `'Hello!'` never triggers the bang check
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
