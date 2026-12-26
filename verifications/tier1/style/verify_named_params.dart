import '../lib/gate_utils.dart';

/// STY-05: Bans positional boolean parameters across lib/domain/**, lib/ports/**, and lib/core/ui/**.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/domain'),
    ...listDartFiles(root, 'lib/ports'),
    ...listDartFiles(root, 'lib/core/ui'),
  ];
  final violations = <GateViolation>[];
  // Multiline scan: matches `(..., bool foo` before any `{` named parameter block
  final posBoolRx = RegExp(r'\([^\{\)]*\bbool\??\s+[a-zA-Z_][a-zA-Z0-9_]*\s*[,)]', dotAll: true);

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in posBoolRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'STY-05',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Positional bool parameter forbidden (use named parameter `{required bool ...}`)',
        ),
      );
    }
  }

  finishGate('STY-05', violations);
}
