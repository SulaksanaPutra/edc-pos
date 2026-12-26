import '../lib/gate_utils.dart';

/// TOK-02: Zero raw BorderRadius/Radius constructors in lib/features/** (use AegisRadii.*).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];
  final radiusRx = RegExp(
    r'\b(?:BorderRadius\.(?:circular|all|only|vertical|horizontal)|Radius\.(?:circular|elliptical))\s*\(',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (radiusRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-02',
            file: rel,
            line: i + 1,
            message: 'Raw corner radius constructor in feature screen (use AegisRadii.*)',
          ),
        );
      }
    }
  }

  finishGate('TOK-02', violations);
}
