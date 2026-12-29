import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/adapters/database');
  final violations = <GateViolation>[];
  final insertOrReplaceRx = RegExp(r'\bINSERT\s+OR\s+REPLACE\b', caseSensitive: false);

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final m in insertOrReplaceRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-06',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message:
              'Avoid INSERT OR REPLACE (triggers DELETE+INSERT and breaks ON DELETE RESTRICT foreign keys). '
              'Use INSERT INTO ... ON CONFLICT(...) DO UPDATE SET ... instead.',
        ),
      );
    }
  }

  finishGate('DB-06', violations);
}
