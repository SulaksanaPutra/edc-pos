import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final lockRx = RegExp(r'!\s*kReleaseMode\s*&&|&&\s*!\s*kReleaseMode\b');
  final boundaryRx = RegExp('[;{}]');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final source = stripDartCommentsPreservingLines(file.readAsStringSync());
    final code = stripDartStringsPreservingLines(source);
    for (final m in 'ENABLE_CHAOS'.allMatches(source)) {
      final start = code.lastIndexOf(boundaryRx, m.start) + 1;
      final end = code.indexOf(boundaryRx, m.start);
      final statement = code.substring(start, end < 0 ? code.length : end);
      if (lockRx.hasMatch(statement) && !statement.contains('||')) continue;
      violations.add(
        GateViolation(
          ruleId: 'SEC-07',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message:
              'Every ENABLE_CHAOS check must be joined with `!kReleaseMode &&` in the same '
              'expression to prevent release-mode chaos activation.',
        ),
      );
    }
  }

  finishGate('SEC-07', violations);
}
