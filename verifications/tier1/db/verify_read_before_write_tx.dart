import '../lib/gate_utils.dart';

/// DB-05: In DAO `resume*` transaction methods, target row existence (`getSingleOrNull` / `row == null`)
/// must be verified BEFORE inserting any auto-parked companion row to prevent orphan records.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/adapters/database/daos');
  final violations = <GateViolation>[];

  final resumeSigRx = RegExp(r'Future<[^>]+>\s+resume[A-Za-z0-9_]*\s*\(');
  final insertRx = RegExp(r'_insert[A-Za-z0-9_]*\s*\(');
  final nullCheckRx = RegExp(r'if\s*\(\s*row\s*==\s*null\s*\)');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final m in resumeSigRx.allMatches(cleaned)) {
      final windowEnd = (m.start + 1800).clamp(0, cleaned.length);
      final snippet = cleaned.substring(m.start, windowEnd);
      final insMatch = insertRx.firstMatch(snippet);
      final chkMatch = nullCheckRx.firstMatch(snippet);
      if (insMatch != null && chkMatch != null && insMatch.start < chkMatch.start) {
        final lineNum = cleaned.substring(0, m.start + insMatch.start).split('\n').length;
        violations.add(
          GateViolation(
            ruleId: 'DB-05',
            file: rel,
            line: lineNum,
            message:
                'Transaction inserts companion row before verifying target row exists (`if (row == null)`).',
          ),
        );
      }
    }
  }

  finishGate('DB-05', violations);
}
