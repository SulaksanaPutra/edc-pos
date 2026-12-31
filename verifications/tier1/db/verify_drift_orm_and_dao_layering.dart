import 'dart:io';

import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  final appDbFile = File('$root/lib/adapters/database/app_database.dart');
  if (appDbFile.existsSync()) {
    final source = appDbFile.readAsStringSync();
    final stripped = stripCommentsAndStrings(source);
    if (!RegExp(r'@DriftDatabase\s*\(\s*tables\s*:').hasMatch(stripped)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-09',
          file: 'lib/adapters/database/app_database.dart',
          line: 1,
          message: 'PosDatabase must use @DriftDatabase(tables: [...]) to register Drift tables.',
        ),
      );
    }
    final emptyTablesRx = RegExp(r'get\s+allTables\s*=>\s*const\s*(?:<[^>]+>)?\s*\[\s*\]');
    final match = emptyTablesRx.firstMatch(stripped);
    if (match != null) {
      violations.add(
        GateViolation(
          ruleId: 'DB-09',
          file: 'lib/adapters/database/app_database.dart',
          line: lineNumberAtOffset(stripped, match.start),
          message: 'Do not return an empty allTables list; wire Drift tables via @DriftDatabase.',
        ),
      );
    }
  }

  final rawSqlRx = RegExp(r'\b(?:customSelect|customInsert|customUpdate|customStatement)\s*\(');
  for (final file in listDartFiles(root, 'lib/adapters/database/daos')) {
    final rel = toRelativePath(root, file.path);
    if (rel.endsWith('/pragma_dao.dart')) continue;
    final stripped = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in rawSqlRx.allMatches(stripped)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-09',
          file: rel,
          line: lineNumberAtOffset(stripped, m.start),
          message:
              'Use Drift ORM query builders instead of raw SQL (${m.group(0)}) outside pragma_dao.dart.',
        ),
      );
    }
  }

  final rawFragmentRx = RegExp(
    r'\bCustomExpression\b|\.\s*(?:runSelect|runInsert|runUpdate|runDelete|runCustom)\s*\(',
  );
  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    if (rel.endsWith('/daos/pragma_dao.dart')) continue;
    final stripped = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in rawFragmentRx.allMatches(stripped)) {
      violations.add(
        GateViolation(
          ruleId: 'DB-09',
          file: rel,
          line: lineNumberAtOffset(stripped, m.start),
          message:
              'Raw SQL text (${m.group(0)}) allows injection; use typed Drift expressions '
              'such as column.equals(value).',
        ),
      );
    }
  }

  final repoWrapperRx = RegExp(
    r'class\s+\w*RepositoryImpl\s+implements\s+\w*Port\b[\s\S]*?\b\w+Dao\b',
  );
  for (final file in listDartFiles(root, 'lib/adapters/database')) {
    final rel = toRelativePath(root, file.path);
    final stripped = stripCommentsAndStrings(file.readAsStringSync());
    final match = repoWrapperRx.firstMatch(stripped);
    if (match != null) {
      violations.add(
        GateViolation(
          ruleId: 'DB-09',
          file: rel,
          line: lineNumberAtOffset(stripped, match.start),
          message:
              'Avoid pass-through *RepositoryImpl wrappers around DAOs; '
              'have the DAO implement its *Port directly.',
        ),
      );
    }
  }

  finishGate('DB-09', violations);
}
