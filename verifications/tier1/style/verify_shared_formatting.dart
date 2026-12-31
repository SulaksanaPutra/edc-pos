import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final rules = <RegExp, String>{
    RegExp(r'\.padLeft\(\s*2\b'): 'Use DateTimeFormatter for time and countdown text.',
    RegExp(r"replaceFirst\(\s*RegExp\(r'\^0"): 'Use DigitEntry.append for keypad input.',
  };

  for (final dir in const <String>['lib/core', 'lib/features', 'lib/tenants']) {
    for (final file in listDartFiles(root, dir)) {
      final rel = toRelativePath(root, file.path);
      if (rel.startsWith('lib/core/utils/')) {
        continue;
      }
      final source = file.readAsStringSync();
      for (final rule in rules.entries) {
        for (final m in rule.key.allMatches(source)) {
          violations.add(
            GateViolation(
              ruleId: 'STY-23',
              file: rel,
              line: lineNumberAtOffset(source, m.start),
              message: rule.value,
            ),
          );
        }
      }
    }
  }

  finishGate('STY-23', violations);
}
