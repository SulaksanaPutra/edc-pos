import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final uuidCiRx = RegExp(r'caseSensitive\s*:\s*false');
  final keySetRx = RegExp(r'_usedKeys\.contains\(');
  final lowerRx = RegExp(r'\.toLowerCase\(\)');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    if (uuidCiRx.hasMatch(cleaned) && keySetRx.hasMatch(cleaned) && !lowerRx.hasMatch(cleaned)) {
      final m = keySetRx.firstMatch(cleaned);
      final lineNum = m == null ? 1 : cleaned.substring(0, m.start).split('\n').length;
      violations.add(
        GateViolation(
          ruleId: 'SEC-08',
          file: rel,
          line: lineNum,
          message:
              'Case-insensitive UUID deduplication must normalize keys via `.toLowerCase()` before Set/Map lookup.',
        ),
      );
    }
  }

  finishGate('SEC-08', violations);
}
