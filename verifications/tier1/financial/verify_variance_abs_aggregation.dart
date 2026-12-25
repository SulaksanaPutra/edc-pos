import '../lib/gate_utils.dart';

/// FIN-08: Bans signed summation of rail variances (e.g. `sum + row.varianceMinor` without `.abs()`)
/// so opposite-sign variances across rails cannot cancel to 0 and bypass supervisor EOD gates.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/domain'),
    ...listDartFiles(root, 'lib/features/supervisor_console'),
  ];
  final violations = <GateViolation>[];

  final signedVarianceFoldRx = RegExp(r'\+\s*[a-zA-Z0-9_]+\.varianceMinor(?!\s*\.abs\s*\()');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (signedVarianceFoldRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-08',
            file: rel,
            line: i + 1,
            message:
                'Aggregate rail variances using `.varianceMinor.abs()` so opposite-sign discrepancies cannot cancel to 0.',
          ),
        );
      }
    }
  }

  finishGate('FIN-08', violations);
}
