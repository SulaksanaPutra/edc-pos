import '../lib/gate_utils.dart';

/// STY-13: Bans all comments (`//`, `///`, and `/* ... */`) in `lib/**`.
///
/// Only `SEC-04`-governed analyzer suppression directives (`// ignore:` /
/// `// ignore_for_file:`) are allowed.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final files = listDartFiles(root, 'lib');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = file.readAsStringSync().split('\n');
    for (var i = 0; i < lines.length; i++) {
      final trimmed = lines[i].trimLeft();
      if (trimmed.startsWith('// ignore:') || trimmed.startsWith('// ignore_for_file:')) {
        continue;
      }
      if (trimmed.startsWith('//') || trimmed.startsWith('/*')) {
        violations.add(
          GateViolation(
            ruleId: 'STY-13',
            file: rel,
            line: i + 1,
            message: 'Comments are banned in lib/** by STY-13: "$trimmed"',
          ),
        );
      }
    }
  }

  finishGate('STY-13', violations);
}
