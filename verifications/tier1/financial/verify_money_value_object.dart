import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/ports')];
  final violations = <GateViolation>[];

  final rawIntMinorRx = RegExp(r'\bint\??\s+([a-zA-Z0-9_]*Minor)\b');
  final legacyMoneyIdrRx = RegExp(r'\bMoneyIdr\b');

  const excludedPaths = <String>{
    'lib/domain/value_objects/money.dart',
    'lib/domain/financial/money_formatter.dart',
  };

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (legacyMoneyIdrRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-10',
            file: rel,
            line: i + 1,
            message: 'Legacy MoneyIdr reference forbidden; use multi-currency Money value object.',
          ),
        );
      }
      if (excludedPaths.contains(rel)) continue;
      for (final m in rawIntMinorRx.allMatches(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-10',
            file: rel,
            line: i + 1,
            message:
                'Raw int monetary field/parameter "${m.group(1)}" forbidden in domain/ports; use Money value object.',
          ),
        );
      }
    }
  }

  finishGate('FIN-10', violations);
}
