import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final helperRx = RegExp(r'\bWidget\??\s+_build\w*\(([^)]*)\)');
  final partRx = RegExp(r'''^part\s+(?:of\s+)?['"](?![^'"]*\.g\.dart)''', multiLine: true);

  void report(String rel, String source, int offset, String message) {
    violations.add(
      GateViolation(
        ruleId: 'STY-24',
        file: rel,
        line: lineNumberAtOffset(source, offset),
        message: message,
      ),
    );
  }

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final m in helperRx.allMatches(source)) {
      if (!m.group(1)!.contains('Animation<double>')) {
        report(rel, source, m.start, 'Replace the _build helper with a widget class.');
      }
    }
    for (final m in partRx.allMatches(source)) {
      report(rel, source, m.start, 'Use an imported file instead of part.');
    }
  }

  finishGate('STY-24', violations);
}
