import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final rules = <RegExp, String>{
    RegExp(r'register\w*<\w*Adapter>'): 'Register adapters by their port type only.',
    RegExp(r'class\s+\w+[^{]*\bimplements\s+\w+Port\b'):
        'Port implementations belong in lib/adapters/**.',
  };

  for (final file in listDartFiles(root, 'lib/core/di')) {
    final source = file.readAsStringSync();
    for (final rule in rules.entries) {
      for (final m in rule.key.allMatches(source)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-20',
            file: toRelativePath(root, file.path),
            line: lineNumberAtOffset(source, m.start),
            message: rule.value,
          ),
        );
      }
    }
  }

  finishGate('ARCH-20', violations);
}
