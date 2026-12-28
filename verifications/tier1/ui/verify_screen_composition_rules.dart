import '../lib/gate_utils.dart';

/// UI-13: Enforces systemic screen and modal composition discipline across `lib/features/**`:
/// 1. Bans ad-hoc arithmetic offsets on `Spacing.tabletBreakpoint` (e.g. `Spacing.tabletBreakpoint - 64`).
///    Use `ResponsiveScaffold.isTabletWidth(width)` or `width >= Spacing.tabletBreakpoint`.
/// 2. Bans double-nested `ModalSheet` (a file calling `ModalSheet.show(...)` while also
///    returning `ModalSheet(...)` in `build()`).
/// 3. Bans redundant `SingleChildScrollView` directly inside `ModalSheet.child:` because
///    `ModalSheet` already owns scrollability.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];

  final breakpointOffsetRx = RegExp(
    r'(?:Spacing\.tabletBreakpoint\s*[+\-*/]|[+\-*/]\s*Spacing\.tabletBreakpoint)',
  );
  final modalShowRx = RegExp(r'\bModalSheet\.show\s*(?:<[^>]+>)?\s*\(');
  final modalCtorRx = RegExp(r'(?<![A-Za-z0-9_.])ModalSheet\s*\(');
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
              'Use ResponsiveScaffold.isTabletWidth(width) or width >= Spacing.tabletBreakpoint.',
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
              'Avoid double-nesting ModalSheet: a widget presented via ModalSheet.show(...) '
              'must not return another ModalSheet(...) in build().',
        ),
      );
    }

    for (final span in findBalancedConstructorSpans(clean, 'ModalSheet')) {
      final scrollMatch = redundantScrollChildRx.firstMatch(span.body);
      if (scrollMatch != null) {
        violations.add(
          GateViolation(
            ruleId: 'UI-13',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + scrollMatch.start),
            message:
                'ModalSheet already wraps its child in SingleChildScrollView; '
                'remove the redundant inner SingleChildScrollView.',
          ),
        );
      }
    }
  }

  finishGate('UI-13', violations);
}
