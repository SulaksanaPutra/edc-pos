import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final rawRpRx = RegExp(r'''['"]Rp\s+[\$\d]''');
  final numericPrimitiveRx = RegExp(
    r'_(?:currency|countdown|count|counter|timer|qty|quantity|stepper|keypad|amount)(?:_\w+)?\.dart$',
  );
  final tabularRx = RegExp(r'\btabularFigures\(\)|\bPosTypography\.tabularFeatures\b');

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
                'Raw "Rp " currency formatting forbidden in features (use PosCurrencyText with int minor units)',
          ),
        );
      }
    }
  }

  for (final file in listDartFiles(root, 'lib/core/ui/primitives')) {
    final rel = toRelativePath(root, file.path);
    if (!numericPrimitiveRx.hasMatch(rel)) continue;
    if (tabularRx.hasMatch(stripCommentsAndStrings(file.readAsStringSync()))) continue;
    violations.add(
      GateViolation(
        ruleId: 'TOK-04',
        file: rel,
        line: 1,
        message: 'Primitive that shows changing numbers must use FontFeature.tabularFigures()',
      ),
    );
  }

  finishGate('TOK-04', violations);
}
