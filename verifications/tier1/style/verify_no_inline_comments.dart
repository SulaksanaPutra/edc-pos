import '../lib/gate_utils.dart';

const List<String> _scannedDirs = <String>[
  'lib',
  'test',
  'packages',
  'tool',
  'verifications',
  'web',
  'integration_test',
];

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  for (final dir in _scannedDirs) {
    final files = listDartFiles(root, dir);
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
              message: 'Comments are banned in $dir/** by STY-13: "$trimmed"',
            ),
          );
        }
      }
    }
  }

  finishGate('STY-13', violations);
}
