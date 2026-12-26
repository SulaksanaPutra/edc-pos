import '../lib/gate_utils.dart';

/// STY-02: Zero `double` or `num` types anywhere in lib/domain/**.
/// Forces integer minor units (MoneyIdr / int) and integer basis points (e.g. 1100 bps = 11.00% PPN).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/domain');
  final violations = <GateViolation>[];
  final floatTypeRx = RegExp(r'\b(?:double|num)\b');
  final floatLiteralAssignRx = RegExp(
    r'\b(?:var|final|const)\s+[a-zA-Z_][a-zA-Z0-9_]*\s*=\s*-?\d+\.\d+',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (floatTypeRx.hasMatch(lines[i]) || floatLiteralAssignRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'STY-02',
            file: rel,
            line: i + 1,
            message:
                'Floating-point type (double/num) is strictly banned in lib/domain/ (use int minor units or bps)',
          ),
        );
      }
    }
  }

  finishGate('STY-02', violations);
}
