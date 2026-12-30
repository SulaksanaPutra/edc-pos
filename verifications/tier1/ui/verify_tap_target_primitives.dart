import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final bannedRx = RegExp(r'\b(?:TextButton|IconButton|GestureDetector|InkWell)\s*[.(]');

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final m in bannedRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-22',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message:
              'Use PosTextButton, PosIconButton, or PosPressable instead of raw TextButton/IconButton/GestureDetector/InkWell in features.',
        ),
      );
    }
  }

  finishGate('UI-22', violations);
}
