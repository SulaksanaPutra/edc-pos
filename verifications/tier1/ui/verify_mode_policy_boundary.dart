import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];

  final modeBoolRx = RegExp(r'\b(?:isSelfCheckout|isCashierAdmin|isGuestSelfCheckout)\b');
  final modeBranchRx = RegExp(
    r'(?:==|!=)\s*AccessMode\.(?:selfCheckout|cashierAdmin)|'
    r'AccessMode\.(?:selfCheckout|cashierAdmin)\s*(?:==|!=)|'
    r'case\s+AccessMode\.(?:selfCheckout|cashierAdmin)',
  );
  final emptyConstraintsRx = RegExp(r'\bconstraints\s*:\s*(?:const\s+)?BoxConstraints\s*\(\s*\)');
  final shrinkWrapRx = RegExp(r'\bMaterialTapTargetSize\.shrinkWrap\b');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final isWidgetFile = rel.contains('/presentation/widgets/') && !rel.endsWith('_screen.dart');
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    if (isWidgetFile) {
      for (final m in modeBoolRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-20',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Do not branch on ${m.group(0)} inside presentation/widgets/. '
                'Map AccessMode once at the screen/application boundary via a capability policy '
                '(e.g. RegisterModePolicy) and pass explicit flags or copy.',
          ),
        );
      }

      for (final m in modeBranchRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-20',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Do not branch directly on AccessMode inside presentation/widgets/. '
                'Resolve mode capabilities once in a policy class and pass explicit flags.',
          ),
        );
      }
    }

    for (final span in findBalancedConstructorSpans(clean, 'IconButton')) {
      if (emptyConstraintsRx.hasMatch(span.body) && !shrinkWrapRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-20',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset),
            message:
                'IconButton with BoxConstraints() still inflates row height to 40-48px under '
                'Material 3 padded tap targets. Use InkWell + Padding(all: Spacing.xxs) for '
                'compact inline icons, or pass MaterialTapTargetSize.shrinkWrap explicitly.',
          ),
        );
      }
    }
  }

  finishGate('UI-20', violations);
}
