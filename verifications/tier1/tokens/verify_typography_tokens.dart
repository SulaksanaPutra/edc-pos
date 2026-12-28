import '../lib/gate_utils.dart';

/// TOK-03: Zero raw `fontSize:` declarations anywhere in `lib/**` outside `lib/core/theme/tokens.dart`
/// (catches both `TextStyle(fontSize: ...)` and `.copyWith(fontSize: ...)`).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final fontSizeRx = RegExp(r'\bfontSize\s*:');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/theme/tokens.dart') {
      continue;
    }
    final clean = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in fontSizeRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'TOK-03',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Raw fontSize: forbidden outside lib/core/theme/tokens.dart (use PosTypography.* tokens instead).',
        ),
      );
    }
  }

  finishGate('TOK-03', violations);
}
