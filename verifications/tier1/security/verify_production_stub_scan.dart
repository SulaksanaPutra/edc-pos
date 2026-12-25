import '../lib/gate_utils.dart';

/// SEC-05: Fails if lib/ contains TODO, FIXME, UnimplementedError, or placeholder stub throws.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final stubPatterns = <(RegExp, String)>[
    (RegExp(r'(?://|/\*).*?\b(?:TODO|FIXME)\b'), 'Unresolved TODO/FIXME marker in lib/'),
    (RegExp(r'\bUnimplementedError\s*\('), 'UnimplementedError stub in lib/'),
    (
      RegExp(r'''throw\s+['"]not implemented['"]''', caseSensitive: false),
      'Placeholder throw stub in lib/',
    ),
  ];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = file.readAsStringSync().split('\n');
    for (var i = 0; i < lines.length; i++) {
      for (final (rx, reason) in stubPatterns) {
        if (rx.hasMatch(lines[i])) {
          violations.add(GateViolation(ruleId: 'SEC-05', file: rel, line: i + 1, message: reason));
        }
      }
    }
  }

  finishGate('SEC-05', violations);
}
