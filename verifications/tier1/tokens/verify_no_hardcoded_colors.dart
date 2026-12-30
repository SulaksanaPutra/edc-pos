import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final allowedFiles = {
    'lib/core/theme/tokens.dart',
    'lib/core/theme/theme.dart',
    'lib/core/theme/pos_palette.dart',
  };
  final rawColorRx = RegExp(r'\bColor\s*\(|\bColor\.from(?:ARGB|RGBO)\s*\(');
  final materialColorRx = RegExp(r'\bColors\.(?!transparent\b)[a-zA-Z0-9_]+');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (allowedFiles.contains(rel) ||
        (rel.startsWith('lib/tenants/') && rel.endsWith('_profile.dart'))) {
      continue;
    }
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
