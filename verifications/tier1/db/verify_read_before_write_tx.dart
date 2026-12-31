import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/adapters/database/daos');
  final violations = <GateViolation>[];

  final resumeNameRx = RegExp(r'^_?resume');
  final insertRx = RegExp(r'\b_?insert\w*\s*\(|\.into\s*\(');
  final loadedRowRx = RegExp(r'\b(?:final|var|[A-Z]\w*\??)\s+(\w+)\s*=\s*await\b');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    for (final function in findFunctions(code)) {
      if (!resumeNameRx.hasMatch(function.name)) continue;
      final insert = insertRx.firstMatch(function.body);
      if (insert == null) continue;
      final beforeInsert = function.body.substring(0, insert.start);
      final isRowVerified = loadedRowRx
          .allMatches(beforeInsert)
          .any(
            (m) => RegExp(
              'if\\s*\\(\\s*${m.group(1)}\\s*==\\s*null\\s*\\)',
            ).hasMatch(beforeInsert.substring(m.end)),
          );
      if (!isRowVerified) {
        violations.add(
          GateViolation(
            ruleId: 'DB-07',
            file: rel,
            line: lineNumberAtOffset(code, function.bodyOffset + insert.start),
            message:
                'Transaction inserts a companion row before loading the target row and checking it '
                'exists (`if (row == null)`).',
          ),
        );
      }
    }
  }

  finishGate('DB-07', violations);
}
