import '../lib/gate_utils.dart';

/// SEC-04: Bans // ignore: and // ignore_for_file: unless paired with an explicit `# ticket:` justification.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final ignoreRx = RegExp(r'//\s*ignore(?:_for_file)?\s*:');
  final ticketRx = RegExp(
    r'#\s*ticket\s*:\s*(?!FAKE-|TEST-|TODO-|TMP-|XXX-|NONE-)[A-Z]{2,}-[1-9]\d*\b',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = file.readAsStringSync().split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (ignoreRx.hasMatch(lines[i]) && !ticketRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'SEC-04',
            file: rel,
            line: i + 1,
            message: 'Unjustified analyzer suppression forbidden (append "// # ticket: AEGIS-XXX")',
          ),
        );
      }
    }
  }

  finishGate('SEC-04', violations);
}
