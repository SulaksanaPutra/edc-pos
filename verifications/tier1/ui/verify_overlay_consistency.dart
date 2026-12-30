import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final rawOverlayRx = RegExp(r'\b(?:showGeneralDialog|showModalBottomSheet)\b');
  final showGeneralDialogRx = RegExp(r'\bshowGeneralDialog\b');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    if (rel.startsWith('lib/core/ui/overlays/')) {
      final matches = showGeneralDialogRx.allMatches(source).toList();
      if (matches.length > 1) {
        violations.add(
          GateViolation(
            ruleId: 'UI-23',
            file: rel,
            line: lineNumberAtOffset(source, matches[1].start),
            message:
                'Overlay classes must keep a single showGeneralDialog path (delegate .show() to .present()).',
          ),
        );
      }
      continue;
    }
    for (final m in rawOverlayRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-23',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message:
              'Use PosModalSheet, PosSlideOverDrawer, or PosAnchoredPopover instead of raw showGeneralDialog/showModalBottomSheet.',
        ),
      );
    }
  }

  finishGate('UI-23', violations);
}
