import '../lib/gate_utils.dart';

/// DB-06: Bans `INSERT OR REPLACE` in `lib/adapters/database/**`.
/// In SQLite, `INSERT OR REPLACE` executes DELETE + INSERT when a primary key
/// exists, which fails with `SqliteException(1811): FOREIGN KEY constraint
/// failed` on tables referenced by `ON DELETE RESTRICT`.
/// Always use `INSERT INTO ... ON CONFLICT(...) DO UPDATE SET ...` instead.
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
