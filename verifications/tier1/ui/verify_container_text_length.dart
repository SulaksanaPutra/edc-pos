import '../lib/gate_utils.dart';

/// UI-11: Bans overly long Text literals inside fixed-width SizedBox containers
/// by estimating rendered width from (text length * fontSize * 0.56) against
/// the container width and a max 2-line budget.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  const tokenFontSizes = <String, double>{
    'displayLg': 32,
    'displayMd': 28,
    'displaySm': 24,
    'headlineLg': 22,
    'headlineMd': 20,
    'titleLg': 18,
    'titleMd': 16,
    'titleSm': 14,
    'bodyLg': 16,
    'bodyMd': 14,
    'bodySm': 12,
    'labelLg': 14,
    'labelMd': 12,
    'labelSm': 11,
    'overline': 10,
  };

  final widthRx = RegExp(r'\bwidth\s*:\s*(\d+(?:\.\d+)?)');
  final textLiteralRx = RegExp(r'''Text\s*\(\s*(['"])((?:\\.|(?!\1).)*)\1''');
  final styleTokenRx = RegExp(r'\bPosTypography\.([a-zA-Z]+)\b');
  final fontSizeRx = RegExp(r'\bfontSize\s*:\s*(\d+(?:\.\d+)?)');
  const maxLinesBudget = 2;
  const avgGlyphWidthFactor = 0.56;
  const horizontalInsetEstimate = 32.0;

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final raw = file.readAsStringSync();
    final clean = stripCommentsAndStrings(raw);

    for (final span in findBalancedConstructorSpans(clean, 'SizedBox')) {
      final wm = widthRx.firstMatch(span.body);
      if (wm == null) continue;
      final containerWidth = double.tryParse(wm.group(1)!);
      if (containerWidth == null || containerWidth > 360) continue;

      final usableWidth = containerWidth - horizontalInsetEstimate;
      if (usableWidth <= 0) continue;

      final rawSlice = raw.substring(span.offset, span.offset + span.body.length);
      for (final tm in textLiteralRx.allMatches(rawSlice)) {
        final text = tm.group(2) ?? '';
        if (text.isEmpty || text.contains(r'$')) continue;

        final textSpanOffset = tm.start;
        final textTail = rawSlice.substring(
          textSpanOffset,
          (textSpanOffset + 220).clamp(0, rawSlice.length),
        );

        double? fontSize;
        final fsm = fontSizeRx.firstMatch(textTail);
        if (fsm != null) {
          fontSize = double.tryParse(fsm.group(1)!);
        } else {
          final stm = styleTokenRx.firstMatch(textTail);
          if (stm != null) {
            fontSize = tokenFontSizes[stm.group(1)!];
          }
        }
        fontSize ??= 14;

        final estimatedTextWidth = text.length * fontSize * avgGlyphWidthFactor;
        final maxAllowedWidth = usableWidth * maxLinesBudget;
        if (estimatedTextWidth > maxAllowedWidth) {
          final estLines = (estimatedTextWidth / usableWidth).toStringAsFixed(1);
          violations.add(
            GateViolation(
              ruleId: 'UI-11',
              file: rel,
              line: lineNumberAtOffset(raw, span.offset + tm.start),
              message:
                  'Text ("$text", len=${text.length}, fontSize=${fontSize.toStringAsFixed(0)}) '
                  'estimates ~$estLines lines in SizedBox(width: ${containerWidth.toStringAsFixed(0)}). '
                  'Shorten copy or widen container (max $maxLinesBudget lines).',
            ),
          );
        }
      }
    }
  }

  finishGate('UI-11', violations);
}
