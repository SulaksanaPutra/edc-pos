import '../lib/gate_utils.dart';

const double _defaultFontSize = 15;
const double _fallbackFontSize = 16;

Map<String, double> _readTokenFontSizes(String root) {
  final sizes = <String, double>{};
  final styleRx = RegExp(
    r'\b(\w+)\s*[=:]\s*(?:const\s+)?PosTypeStyle\(\s*fontSize:\s*(\d+(?:\.\d+)?)',
  );
  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    if (rel != 'lib/core/theme/tokens.dart' && !rel.endsWith('_profile.dart')) continue;
    for (final m in styleRx.allMatches(stripCommentsAndStrings(file.readAsStringSync()))) {
      final size = double.parse(m.group(2)!);
      final known = sizes[m.group(1)!] ?? 0;
      if (size > known) sizes[m.group(1)!] = size;
    }
  }
  return sizes;
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final tokenFontSizes = _readTokenFontSizes(root);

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

      final openParen = raw.indexOf('(', span.offset);
      final sliceStart = openParen >= 0 ? openParen + 1 : span.offset;
      final sliceEnd = (sliceStart + span.body.length).clamp(0, raw.length);
      final rawSlice = raw.substring(sliceStart, sliceEnd);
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
            fontSize = tokenFontSizes[stm.group(1)!] ?? _fallbackFontSize;
          }
        }
        fontSize ??= tokenFontSizes['bodyMd'] ?? _defaultFontSize;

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
