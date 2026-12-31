import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  for (final file in listAllRepoDartFiles(root)) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    final lines = source.split('\n');
    final commentFreeLines = stripDartCommentsPreservingLines(source).split('\n');
    for (var i = 0; i < lines.length; i++) {
      final trimmed = lines[i].trimLeft();
      if (trimmed.startsWith('// ignore:') || trimmed.startsWith('// ignore_for_file:')) {
        continue;
      }
      final hasTrailingComment = lines[i].trimRight() != commentFreeLines[i].trimRight();
      if (hasTrailingComment && RegExp(r'// ignore: \w+[^/]*$').hasMatch(lines[i])) {
        continue;
      }
      if (trimmed.startsWith('//') || trimmed.startsWith('/*') || hasTrailingComment) {
        violations.add(
          GateViolation(
            ruleId: 'STY-13',
            file: rel,
            line: i + 1,
            message: 'Comments are banned by STY-13: "$trimmed"',
          ),
        );
      }
    }
  }

  finishGate('STY-13', violations);
}
