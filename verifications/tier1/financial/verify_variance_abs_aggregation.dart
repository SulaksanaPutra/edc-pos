import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/features')];
  final violations = <GateViolation>[];

  final signedVarianceFoldRx = RegExp(
    r'\+=?\s*\(?\s*(?:\w+(?:\[[^\]]*\])?[!?]?\s*\.\s*)*\w*[vV]arianceMinor\b(?:\s*\.\s*minor\b)?(?!\s*\.\s*(?:abs|minor)\b)|'
    r'[vV]arianceMinor\b(?:\s*\.\s*minor\b)?\s*\+(?!\+)',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in signedVarianceFoldRx.allMatches(code)) {
      violations.add(
        GateViolation(
          ruleId: 'FIN-08',
          file: rel,
          line: lineNumberAtOffset(code, m.start),
          message:
              'Aggregate rail variances using `.varianceMinor.abs()` so opposite-sign discrepancies cannot cancel to 0.',
        ),
      );
    }
  }

  finishGate('FIN-08', violations);
}
