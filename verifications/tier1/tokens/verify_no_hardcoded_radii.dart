import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final constructorRx = RegExp(
    r'\b(?:BorderRadius(?:Directional)?\.(?:circular|all|only|vertical|horizontal)|Radius\.(?:circular|elliptical))\s*\(',
  );
  final numericRx = RegExp(
    r'\b(?:BorderRadius(?:Directional)?|Radius)\.(?:circular|elliptical)\s*\(\s*[\d.]',
  );
  final painterRx = RegExp(r'\bextends\s+CustomPainter\b');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/theme/tokens.dart') continue;
    final code = stripCommentsAndStrings(file.readAsStringSync());
    final isFeature = sharedLayerPath(rel).startsWith('lib/features/');
    if (!isFeature && painterRx.hasMatch(code)) continue;
    for (final m in (isFeature ? constructorRx : numericRx).allMatches(code)) {
      violations.add(
        GateViolation(
          ruleId: 'TOK-02',
          file: rel,
          line: lineNumberAtOffset(code, m.start),
          message: isFeature
              ? 'Raw corner radius constructor in feature screen (use Radii.*)'
              : 'Raw corner radius number (use Radii.*)',
        ),
      );
    }
  }

  finishGate('TOK-02', violations);
}
