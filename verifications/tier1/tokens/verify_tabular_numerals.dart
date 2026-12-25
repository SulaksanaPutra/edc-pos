import 'dart:io';
import '../lib/gate_utils.dart';

/// TOK-04: Enforces AegisCurrencyText for currency display and FontFeature.tabularFigures() on currency/timer primitives.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final rawRpRx = RegExp(r'''['"]Rp\s+[\$\d]''');

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (rawRpRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-04',
            file: rel,
            line: i + 1,
            message:
                'Raw "Rp " currency formatting forbidden in features (use AegisCurrencyText with int minor units)',
          ),
        );
      }
    }
  }

  for (final rel in [
    'lib/core/ui/primitives/aegis_currency_text.dart',
    'lib/core/ui/primitives/aegis_countdown_badge.dart',
  ]) {
    final f = File('$root/$rel');
    if (f.existsSync()) {
      final clean = stripDartCommentsPreservingLines(f.readAsStringSync());
      if (!clean.contains('tabularFigures()')) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-04',
            file: rel,
            line: 1,
            message: 'Primitive must declare FontFeature.tabularFigures()',
          ),
        );
      }
    }
  }

  finishGate('TOK-04', violations);
}
