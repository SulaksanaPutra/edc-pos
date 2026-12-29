import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final usdRx = RegExp(r'''\\\$\s*\d|r['"][^'"]*\$\s*\d|\bUS\$|\bUSD\b''');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (line.contains('\u2014')) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-07',
            file: rel,
            line: i + 1,
            message: 'Em-dash (—) forbidden in UI copy (Anti-Slop R-02: use ":", "·", or "-")',
          ),
        );
      }
      if (usdRx.hasMatch(line)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-07',
            file: rel,
            line: i + 1,
            message: 'USD currency literal forbidden in POS (strict IDR Rp XX.XXX only)',
          ),
        );
      }
    }
  }

  finishGate('TOK-07', violations);
}
