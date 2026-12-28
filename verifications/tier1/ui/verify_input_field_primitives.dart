import '../lib/gate_utils.dart';

/// UI-09: Bans raw `TextField(` and `TextFormField(` outside `lib/core/ui/primitives/`
/// so every text and currency input uses shared primitive widgets (`PosTextField` / `PosSearchField`).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final rawInputRx = RegExp(r'\b(?:TextField|TextFormField)\s*\(');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel.startsWith('lib/core/ui/primitives/')) {
      continue;
    }
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    final lines = cleaned.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final m = rawInputRx.firstMatch(lines[i]);
      if (m != null) {
        violations.add(
          GateViolation(
            ruleId: 'UI-09',
            file: rel,
            line: i + 1,
            message:
                'Raw ${m.group(0)} found outside lib/core/ui/primitives/. Use PosTextField or PosSearchField instead.',
          ),
        );
      }
    }
  }

  finishGate('UI-09', violations);
}
