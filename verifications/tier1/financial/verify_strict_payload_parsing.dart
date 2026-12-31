import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/adapters')];
  final violations = <GateViolation>[];
  final rules = <(RegExp, String)>[
    (
      RegExp(
        r'\b(\w*Minor)\s*(?:>=?\s*0\s*\?\s*\1\s*:\s*0\b|<=?\s*0\s*\?\s*0\s*:\s*\1\b)|'
        r'\b\w*Minor\s*\.\s*clamp\s*\(\s*0\b|'
        r'\bmax\s*\(\s*0\s*,\s*\w*Minor\b',
      ),
      'Do not turn a negative amount into 0; reject the payload with a FormatException.',
    ),
    (
      RegExp(r'\.whereType<Map<'),
      'Do not silently drop malformed list entries; reject the payload with a FormatException.',
    ),
  ];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());
    for (final (rx, message) in rules) {
      for (final m in rx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-11',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message: message,
          ),
        );
      }
    }
  }

  finishGate('FIN-11', violations);
}
