import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final railRx = RegExp(r'\bimplements\s+[^{]*\bPaymentRailCapability\b');
  final idRx = RegExp(r'''String\s+get\s+id\s*=>\s*['"]([a-z0-9_]+)['"]''');
  final keyRx = RegExp(r'''['"]tender-option-([^'"$]+)['"]''');

  final railIds = <String>{};
  for (final file in listDartFiles(root, 'lib/features')) {
    final clean = stripDartCommentsPreservingLines(file.readAsStringSync());
    if (!railRx.hasMatch(clean)) continue;
    railIds.addAll(idRx.allMatches(clean).map((m) => m.group(1)!));
  }

  for (final file in listDartFiles(root, 'test_e2e')) {
    final rel = toRelativePath(root, file.path);
    final clean = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final m in keyRx.allMatches(clean)) {
      if (railIds.contains(m.group(1))) continue;
      violations.add(
        GateViolation(
          ruleId: 'UI-26',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Key "tender-option-${m.group(1)}" matches no payment rail. '
              'Known rails: ${(railIds.toList()..sort()).join(', ')}',
        ),
      );
    }
  }

  finishGate('UI-26', violations);
}
