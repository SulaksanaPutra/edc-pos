import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final inlineRx = RegExp(r'(?:>=|<=|>|<)\s*Spacing\.tabletBreakpoint\b');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/ui/layout/pos_responsive_scaffold.dart' ||
        rel == 'lib/core/theme/tokens.dart') {
      continue;
    }
    final source = file.readAsStringSync();
    for (final m in inlineRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-24',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message:
              'Use PosResponsiveScaffold.isTabletWidth(width) instead of inline Spacing.tabletBreakpoint comparisons.',
        ),
      );
    }
  }

  finishGate('UI-24', violations);
}
