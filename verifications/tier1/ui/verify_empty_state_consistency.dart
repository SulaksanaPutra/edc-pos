import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];

  final emptyStateRx = RegExp(r'(?<![A-Za-z0-9_.])EmptyState\s*\(');
  final fillViewportRx = RegExp(r'\bfillViewport\s*:');
  final minMainAxisColumnRx = RegExp(
    r'\bmainAxisSize\s*:\s*MainAxisSize\.min\b',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    for (final span in findBalancedConstructorSpans(clean, 'SlideOverDrawer')) {
      final emptyMatch = emptyStateRx.firstMatch(span.body);
      if (emptyMatch == null) {
        continue;
      }

      if (!fillViewportRx.hasMatch(span.body)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-14',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + emptyMatch.start),
            message:
                'SlideOverDrawer containing EmptyState must pass fillViewport: so the empty state '
                'centers vertically inside the drawer viewport.',
          ),
        );
      }

      for (final colSpan in findBalancedConstructorSpans(span.body, 'Column')) {
        if (emptyStateRx.hasMatch(colSpan.body) &&
            minMainAxisColumnRx.hasMatch(colSpan.body)) {
          violations.add(
            GateViolation(
              ruleId: 'UI-14',
              file: rel,
              line: lineNumberAtOffset(
                clean,
                span.offset + colSpan.offset,
              ),
              message:
                  'Do not wrap EmptyState in Column(mainAxisSize: MainAxisSize.min) inside '
                  'SlideOverDrawer; return EmptyState directly so it centers vertically.',
            ),
          );
        }
      }
    }

    for (final span in findBalancedConstructorSpans(
      clean,
      'SingleChildScrollView',
    )) {
      final emptyMatch = emptyStateRx.firstMatch(span.body);
      if (emptyMatch != null) {
        violations.add(
          GateViolation(
            ruleId: 'UI-14',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + emptyMatch.start),
            message:
                'EmptyState inside SingleChildScrollView has unbounded vertical height and will '
                'pin to the top. Place EmptyState inside Expanded or SlideOverDrawer(fillViewport: true).',
          ),
        );
      }
    }
  }

  finishGate('UI-14', violations);
}
