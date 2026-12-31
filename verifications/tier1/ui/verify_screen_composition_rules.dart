import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];

  final breakpointOffsetRx = RegExp(
    r'(?:Spacing\.tabletBreakpoint\s*[+\-*/]|[+\-*/]\s*Spacing\.tabletBreakpoint)',
  );
  final modalShowRx = RegExp(r'\b(?:Pos)?ModalSheet\.show\s*(?:<[^()]*>)?\s*\(');
  final modalCtorRx = RegExp(r'(?<![A-Za-z0-9_.])PosModalSheet\s*\(');
  final redundantScrollChildRx = RegExp(r'\bchild\s*:\s*(?:const\s+)?SingleChildScrollView\s*\(');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    for (final m in breakpointOffsetRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-13',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Do not offset Spacing.tabletBreakpoint with ad-hoc arithmetic. '
              'Use PosResponsiveScaffold.isTabletWidth(width) or width >= Spacing.tabletBreakpoint.',
        ),
      );
    }

    final showMatch = modalShowRx.firstMatch(clean);
    final ctorMatch = modalCtorRx.firstMatch(clean);
    if (showMatch != null && ctorMatch != null) {
      violations.add(
        GateViolation(
          ruleId: 'UI-13',
          file: rel,
          line: lineNumberAtOffset(clean, ctorMatch.start),
          message:
              'Avoid double-nesting PosModalSheet: a widget presented via PosModalSheet.show(...) '
              'must not return another PosModalSheet(...) in build().',
        ),
      );
    }

    for (final span in findBalancedConstructorSpans(clean, 'PosModalSheet')) {
      final scrollMatch = redundantScrollChildRx.firstMatch(span.body);
      if (scrollMatch != null) {
        violations.add(
          GateViolation(
            ruleId: 'UI-13',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + scrollMatch.start),
            message:
                'PosModalSheet already wraps its child in SingleChildScrollView; '
                'remove the redundant inner SingleChildScrollView.',
          ),
        );
      }
    }
  }

  finishGate('UI-13', violations);
}
