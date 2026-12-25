import '../lib/gate_utils.dart';

/// TOK-03: Zero raw TextStyle(fontSize: ...) declarations in lib/features/** (balanced-paren scan).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];
  final fontSizeRx = RegExp(r'\bfontSize\s*:');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());
    for (final span in findBalancedConstructorSpans(clean, 'TextStyle')) {
      if (fontSizeRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-03',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset),
            message:
                'Raw TextStyle(fontSize: ...) forbidden in features (use AegisTypography.* or textTheme)',
          ),
        );
      }
    }
  }

  finishGate('TOK-03', violations);
}
