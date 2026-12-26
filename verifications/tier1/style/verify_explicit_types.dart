import '../lib/gate_utils.dart';

/// STY-01: Bans `dynamic` in lib/domain/**, lib/ports/**, and lib/features/** (zero untyped escapes).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/domain'),
    ...listDartFiles(root, 'lib/ports'),
    ...listDartFiles(root, 'lib/features'),
  ];
  final violations = <GateViolation>[];
  final dynamicRx = RegExp(r'\bdynamic\b');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (dynamicRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'STY-01',
            file: rel,
            line: i + 1,
            message:
                'Type "dynamic" is forbidden in domain/ports/features (declare explicit static types)',
          ),
        );
      }
    }
  }

  finishGate('STY-01', violations);
}
