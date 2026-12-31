import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final badFlagRx = RegExp(
    r'\b(barrierDismissible|isDismissible|enableDrag)\s*:\s*(true|!\s*\w+)\b',
  );
  final badDefaultRx = RegExp(
    r'\b(?:bool\??\s+|this\.)(?:barrierDismissible|isDismissible|enableDrag)\s*=\s*true\b',
  );
  final nullableBarrierDefaultRx = RegExp(
    r'\bbool\?\s+(?:barrierDismissible|isDismissible|enableDrag)\b',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    for (final m in badFlagRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-17',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Modals and drawers must not dismiss on scrim tap or drag '
              '(${m.group(1)}: ${m.group(2)}). Use explicit close controls and default to false.',
        ),
      );
    }

    for (final m in badDefaultRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-17',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Default dismissible/drag parameter must be false, not true.',
        ),
      );
    }

    for (final m in nullableBarrierDefaultRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-17',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Declare dismissible/drag flags as `bool ... = false`, not nullable `bool?`.',
        ),
      );
    }
  }

  finishGate('UI-17', violations);
}
