import '../lib/gate_utils.dart';

/// UI-17: Enforces explicit-only dismissal on all modals and drawers across `lib/`.
/// Popovers (`anchored_popover.dart`) are intentionally excluded because anchored
/// menus dismiss on outside click.
///
/// Rules:
/// 1. Bans `barrierDismissible: true`, `barrierDismissible: !isBlocking`,
///    `isDismissible: true`, `isDismissible: !isBlocking`, `enableDrag: true`,
///    and `enableDrag: !isBlocking` everywhere in `lib/` outside `anchored_popover.dart`.
/// 2. Requires `ModalSheet.present` / `ModalSheet.show` parameter default
///    `bool barrierDismissible = false`.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final badFlagRx = RegExp(
    r'\b(barrierDismissible|isDismissible|enableDrag)\s*:\s*(true|!\s*isBlocking)\b',
  );
  final badDefaultRx = RegExp(r'\bbool\??\s+barrierDismissible\s*=\s*true\b');
  final nullableBarrierDefaultRx = RegExp(r'\bbool\?\s+barrierDismissible\s*,');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/ui/overlays/anchored_popover.dart') {
      continue;
    }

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
          message: 'Default barrierDismissible parameter must be false, not true.',
        ),
      );
    }

    if (rel == 'lib/core/ui/overlays/modal_sheet.dart') {
      for (final m in nullableBarrierDefaultRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-17',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'ModalSheet must declare `bool barrierDismissible = false`, not nullable `bool?`.',
          ),
        );
      }
    }
  }

  finishGate('UI-17', violations);
}
