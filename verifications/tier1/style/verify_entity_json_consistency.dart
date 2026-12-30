import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/domain/entities');
  final violations = <GateViolation>[];

  final fromJsonRx = RegExp(r'\bfactory\s+\w+\.fromJson\s*\(');
  final toJsonRx = RegExp(r'\bMap<String,\s*Object\?>\s+toJson\s*\(');
  final reqDefRx = RegExp(
    r'\bT\s+_req<T>\s*\(\s*Map<String,\s*Object\?>\s+json,\s*String\s+key\s*\)',
  );
  final reqCallRx = RegExp(r'\b_req<[^>]+>\s*\(');
  final staticHelperRx = RegExp(
    r'\bstatic\s+[A-Za-z0-9_<>?]+\s+_(?:require|optional)[A-Za-z0-9_]*\s*\(',
  );
  final snakeJsonKeyRx = RegExp(
    r'''(?:_req<[^>]+>\(\s*json\s*,\s*|json\[\s*|(?<=[\n{,])\s*)['"]([a-z][a-z0-9]*_[a-z0-9_]+)['"](?:\s*:|\s*\]|\s*\))''',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());

    final fromJsonMatch = fromJsonRx.firstMatch(cleaned);
    if (fromJsonMatch == null) {
      continue;
    }

    if (!toJsonRx.hasMatch(cleaned)) {
      violations.add(
        GateViolation(
          ruleId: 'STY-15',
          file: rel,
          line: lineNumberAtOffset(cleaned, fromJsonMatch.start),
          message:
              'Domain entities that define fromJson must also define Map<String, Object?> toJson().',
        ),
      );
    }

    if (!reqDefRx.hasMatch(cleaned) || !reqCallRx.hasMatch(cleaned)) {
      violations.add(
        GateViolation(
          ruleId: 'STY-15',
          file: rel,
          line: lineNumberAtOffset(cleaned, fromJsonMatch.start),
          message:
              'Domain entities with fromJson must use top-level T _req<T>(Map<String, Object?> json, String key).',
        ),
      );
    }

    final staticHelperMatch = staticHelperRx.firstMatch(cleaned);
    if (staticHelperMatch != null) {
      violations.add(
        GateViolation(
          ruleId: 'STY-15',
          file: rel,
          line: lineNumberAtOffset(cleaned, staticHelperMatch.start),
          message:
              'Use top-level T _req<T>() instead of static _require*/_optional* JSON helpers in domain entities.',
        ),
      );
    }

    for (final match in snakeJsonKeyRx.allMatches(cleaned)) {
      final key = match.group(1);
      violations.add(
        GateViolation(
          ruleId: 'STY-15',
          file: rel,
          line: lineNumberAtOffset(cleaned, match.start),
          message:
              'Domain entity JSON key "$key" must use camelCase; map snake_case wire keys in the adapter layer.',
        ),
      );
    }
  }

  finishGate('STY-15', violations);
}
