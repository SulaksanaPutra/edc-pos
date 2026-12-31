import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final catchRx = RegExp(r'\bon\s+DioException\s+catch\s*\(\s*(\w+)[^)]*\)\s*\{');

  for (final file in listDartFiles(root, 'lib/adapters')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.endsWith('_bff_adapter.dart')) continue;
    final clean = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in catchRx.allMatches(clean)) {
      var depth = 1;
      var end = m.end;
      while (end < clean.length && depth > 0) {
        if (clean[end] == '{') depth++;
        if (clean[end] == '}') depth--;
        end++;
      }
      final rawMessageRx = RegExp('\\b${m.group(1)}\\.(?:message|toString)\\b');
      for (final hit in rawMessageRx.allMatches(clean.substring(m.end, end))) {
        violations.add(
          GateViolation(
            ruleId: 'DB-10',
            file: rel,
            line: lineNumberAtOffset(clean, m.end + hit.start),
            message:
                'Do not return raw DioException text; it reaches the cashier. Use a plain-language '
                'message.',
          ),
        );
      }
    }
  }

  finishGate('DB-10', violations);
}
