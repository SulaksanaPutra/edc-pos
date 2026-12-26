import '../lib/gate_utils.dart';

/// UI-07: Bans pairing `TextFormField` `initialValue:` with a `ValueKey(...)` that interpolates
/// volatile/amount values (which destroys widget state and drops focus/cursor on every keystroke).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final formFieldRx = RegExp(r'TextFormField\s*\(');
  final volatileKeyRx = RegExp(r'key\s*:\s*ValueKey\([^)]*(amount|Minor|value|text|qty)[^)]*\)');
  final initialValRx = RegExp(r'initialValue\s*:');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final m in formFieldRx.allMatches(cleaned)) {
      final windowEnd = (m.start + 600).clamp(0, cleaned.length);
      final snippet = cleaned.substring(m.start, windowEnd);
      if (volatileKeyRx.hasMatch(snippet) && initialValRx.hasMatch(snippet)) {
        final lineNum = cleaned.substring(0, m.start).split('\n').length;
        violations.add(
          GateViolation(
            ruleId: 'UI-07',
            file: rel,
            line: lineNum,
            message:
                'TextFormField pairs volatile ValueKey with initialValue (recreates field on keystroke); use a stable TextEditingController keyed by entity ID.',
          ),
        );
      }
    }
  }

  finishGate('UI-07', violations);
}
