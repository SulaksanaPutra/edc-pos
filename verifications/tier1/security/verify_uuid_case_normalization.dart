import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  final caseInsensitiveRx = RegExp(r'caseSensitive\s*:\s*false');
  final keyLookupRx = RegExp(
    r'\b_?(?:(?:used|seen|known|processed|recent)\w*|\w*(?:[kK]ey|[iI]d|[uU]uid)s)\s*\.\s*'
    r'(?:contains|containsKey|add|remove|lookup|putIfAbsent)\s*\(',
  );
  final identifierRx = RegExp(r'^\w+$');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    if (!caseInsensitiveRx.hasMatch(code)) continue;

    bool isNormalized(String expression, Set<String> seen) {
      if (RegExp(r'\.toLowerCase\(\)$').hasMatch(expression)) return true;
      if (!identifierRx.hasMatch(expression) || !seen.add(expression)) return false;
      final assignments = RegExp(
        '\\b$expression\\s*=(?!=)\\s*([^;]+);',
      ).allMatches(code).map((m) => m.group(1)!.trim()).toList();
      return assignments.isNotEmpty &&
          assignments.every((value) {
            final call = RegExp(r'^(\w+)\(\)$').firstMatch(value);
            if (call != null) {
              final helpers = findFunctions(code).where((f) => f.name == call.group(1));
              return helpers.isNotEmpty &&
                  helpers.every(
                    (f) => RegExp(
                      r'\breturn\s+([^;]+);',
                    ).allMatches(f.body).every((m) => isNormalized(m.group(1)!.trim(), seen)),
                  );
            }
            return isNormalized(value, <String>{...seen});
          });
    }

    for (final m in keyLookupRx.allMatches(code)) {
      final argument = code.substring(m.end, matchingCloseIndex(code, m.end - 1)).trim();
      if (isNormalized(argument, <String>{})) continue;
      violations.add(
        GateViolation(
          ruleId: 'SEC-08',
          file: rel,
          line: lineNumberAtOffset(code, m.start),
          message:
              'Case-insensitive UUID deduplication must normalize "$argument" via `.toLowerCase()` '
              'before Set/Map lookup.',
        ),
      );
    }
  }

  finishGate('SEC-08', violations);
}
