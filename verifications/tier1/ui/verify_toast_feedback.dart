import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final bannedRx = RegExp(r'\b(?:ScaffoldMessenger|SnackBar)\b');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final m in bannedRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-21',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'Use PosToast.show(...) instead of ScaffoldMessenger or SnackBar.',
        ),
      );
    }
  }

  finishGate('UI-21', violations);
}
