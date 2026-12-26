import '../lib/gate_utils.dart';

/// DB-04: Zero customSelect / customStatement calls outside lib/adapters/database/daos/**.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final rawSqlRx = RegExp(r'\b(?:customSelect|customStatement|customUpdate|customInsert)\b');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel.startsWith('lib/adapters/database/daos/')) continue;
    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (rawSqlRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'DB-04',
            file: rel,
            line: i + 1,
            message: 'Raw Drift SQL call forbidden outside lib/adapters/database/daos/',
          ),
        );
      }
    }
  }

  finishGate('DB-04', violations);
}
