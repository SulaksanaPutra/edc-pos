import 'dart:io';
import '../lib/gate_utils.dart';

/// TOK-06: Primary cashier primitives must enforce minHeight / height >= 48.0dp.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final targets = [
    'lib/core/ui/primitives/aegis_primary_button.dart',
    'lib/core/ui/primitives/aegis_numeric_keypad.dart',
  ];
  final heightRx = RegExp(r'(?:minHeight|height)\s*[:=]\s*(\d+(?:\.\d+)?)');

  for (final rel in targets) {
    final file = File('$root/$rel');
    if (!file.existsSync()) continue;
    final clean = stripDartCommentsPreservingLines(file.readAsStringSync());
    final matches = heightRx.allMatches(clean).toList();
    if (matches.isEmpty) {
      violations.add(
        GateViolation(
          ruleId: 'TOK-06',
          file: rel,
          line: 1,
          message: 'No explicit height/minHeight >= 48.0 found on primary cashier primitive',
        ),
      );
      continue;
    }
    final maxVal = matches
        .map((m) => double.tryParse(m.group(1)!) ?? 0)
        .reduce((a, b) => a > b ? a : b);
    if (maxVal < 48.0) {
      violations.add(
        GateViolation(
          ruleId: 'TOK-06',
          file: rel,
          line: 1,
          message: 'Touch target height $maxVal is below the mandatory 48.0dp floor',
        ),
      );
    }
  }

  finishGate('TOK-06', violations);
}
