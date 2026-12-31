import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final baseRx = RegExp(r'sealed\s+class\s+([A-Z][a-z0-9]*)\w*Event\b');
  final subRx = RegExp(r'final\s+class\s+(\w+)\s+extends\s+\w+Event\b');

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.contains('/bloc/') || !rel.endsWith('_event.dart')) {
      continue;
    }
    final source = file.readAsStringSync();
    final prefix = baseRx.firstMatch(source)?.group(1);
    if (prefix == null) {
      continue;
    }
    for (final m in subRx.allMatches(source)) {
      if (!m.group(1)!.startsWith(prefix)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-20',
            file: rel,
            line: lineNumberAtOffset(source, m.start),
            message: 'Event ${m.group(1)} must start with the BLoC prefix "$prefix".',
          ),
        );
      }
    }
  }

  finishGate('STY-20', violations);
}
