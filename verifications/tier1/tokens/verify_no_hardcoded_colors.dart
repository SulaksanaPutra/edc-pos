import '../lib/gate_utils.dart';

/// TOK-01: Zero Color(0x...), Color.fromARGB/RGBO, or Colors.<name> outside tokens.dart & theme.dart.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final allowedFiles = {'lib/core/theme/tokens.dart', 'lib/core/theme/theme.dart'};
  final rawColorRx = RegExp(r'\bColor\s*\(|\bColor\.from(?:ARGB|RGBO)\s*\(');
  final materialColorRx = RegExp(r'\bColors\.(?!transparent\b)[a-zA-Z0-9_]+');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (allowedFiles.contains(rel)) continue;
    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (rawColorRx.hasMatch(lines[i]) || materialColorRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-01',
            file: rel,
            line: i + 1,
            message: 'Hardcoded color literal forbidden outside tokens.dart (use PosColors.*)',
          ),
        );
      }
    }
  }

  finishGate('TOK-01', violations);
}
