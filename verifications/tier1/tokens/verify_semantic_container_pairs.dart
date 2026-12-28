import '../lib/gate_utils.dart';

/// TOK-12: Enforces semantic container-to-foreground color pairing across `lib/**`:
/// 1. Tonal containers (`PosColors.<tone>Container`) must not mix foreground or border colors
///    from a different semantic tone, and must use `on<Tone>Container` rather than raw base
///    hues (`success`, `warning`, `error`) for text inside pastel containers.
/// 2. Solid semantic containers (`PosColors.primary`, `PosColors.error`) must pair with
///    `onPrimary` / `onError` rather than `onSurface` or a conflicting tone.
/// 3. Primitive palette constructors (`*Palette`, `*Tokens`, `*Style`) that declare
///    `background: PosColors.<tone>Container` must pair matching `foreground` / `border` tones.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final toneMap = <String, String>{
    'primary': 'primary',
    'onPrimary': 'primary',
    'primaryContainer': 'primary',
    'onPrimaryContainer': 'primary',
    'success': 'success',
    'onSuccess': 'success',
    'successContainer': 'success',
    'onSuccessContainer': 'success',
    'warning': 'warning',
    'onWarning': 'warning',
    'warningContainer': 'warning',
    'onWarningContainer': 'warning',
    'error': 'error',
    'onError': 'error',
    'errorContainer': 'error',
    'onErrorContainer': 'error',
  };

  final rawBaseHues = <String>{'success', 'warning', 'error'};
  final neutralOnColors = <String>{'onSurface', 'onSurfaceContainer', 'onSurfaceVariant'};

  final bgContainerRx = RegExp(
    r'\bcolor\s*:\s*PosColors\.(primaryContainer|successContainer|warningContainer|errorContainer|primary|error)\b',
  );
  final paletteBgRx = RegExp(
    r'\bbackground\s*:\s*PosColors\.(primaryContainer|successContainer|warningContainer|errorContainer|primary|error)\b',
  );
  final paletteFgRx = RegExp(r'\b(?:foreground|defaultForeground)\s*:\s*PosColors\.([a-zA-Z]+)\b');
  final paletteBorderRx = RegExp(r'\bborder\s*:\s*PosColors\.([a-zA-Z]+)\b');
  final borderColorRx = RegExp(r'\bBorder\.all\s*\([^)]*?\bcolor\s*:\s*PosColors\.([a-zA-Z]+)\b');
  final fgColorRx = RegExp(r'\bcolor\s*:\s*PosColors\.([a-zA-Z]+)\b');

  void checkBoxDecorationSpan(String rel, String clean, ({String body, int offset}) span) {
    final bgMatch = bgContainerRx.firstMatch(span.body);
    if (bgMatch == null) return;
    final bgToken = bgMatch.group(1)!;
    final bgTone = toneMap[bgToken]!;

    for (final bm in borderColorRx.allMatches(span.body)) {
      final borderToken = bm.group(1)!;
      final borderTone = toneMap[borderToken];
      if (borderTone != null && borderTone != bgTone) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-12',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + bm.start),
            message:
                'Border color PosColors.$borderToken conflicts with background PosColors.$bgToken.',
          ),
        );
      }
    }
  }

  void checkPaletteSpan(String rel, String clean, ({String body, int offset}) span) {
    final bgMatch = paletteBgRx.firstMatch(span.body);
    if (bgMatch == null) return;
    final bgToken = bgMatch.group(1)!;
    final bgTone = toneMap[bgToken]!;
    final isPastel = bgToken.endsWith('Container');

    for (final fm in paletteFgRx.allMatches(span.body)) {
      final fgToken = fm.group(1)!;
      final fgTone = toneMap[fgToken];
      if (fgTone != null && fgTone != bgTone) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-12',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + fm.start),
            message:
                'Palette foreground PosColors.$fgToken conflicts with background PosColors.$bgToken.',
          ),
        );
      } else if (isPastel && rawBaseHues.contains(fgToken)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-12',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + fm.start),
            message:
                'Use PosColors.on${bgToken[0].toUpperCase()}${bgToken.substring(1)} instead of raw PosColors.$fgToken on PosColors.$bgToken.',
          ),
        );
      } else if (!isPastel && neutralOnColors.contains(fgToken)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-12',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + fm.start),
            message:
                'Avoid neutral PosColors.$fgToken on solid PosColors.$bgToken; use on${bgToken[0].toUpperCase()}${bgToken.substring(1)}.',
          ),
        );
      }
    }

    for (final bm in paletteBorderRx.allMatches(span.body)) {
      final borderToken = bm.group(1)!;
      final borderTone = toneMap[borderToken];
      if (borderTone != null && borderTone != bgTone) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-12',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset + bm.start),
            message:
                'Palette border PosColors.$borderToken conflicts with background PosColors.$bgToken.',
          ),
        );
      }
    }
  }

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/theme/tokens.dart' || rel == 'lib/core/theme/theme.dart') {
      continue;
    }
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    for (final span in findBalancedConstructorSpans(clean, 'BoxDecoration')) {
      checkBoxDecorationSpan(rel, clean, span);
    }

    for (final ctor in <String>['Container', 'DecoratedBox']) {
      for (final span in findBalancedConstructorSpans(clean, ctor)) {
        final decMatch = RegExp(
          r'\bdecoration\s*:\s*(?:const\s+)?BoxDecoration\s*\(',
        ).firstMatch(span.body);
        if (decMatch == null) continue;
        final subClean = span.body.substring(decMatch.start);
        final decSpans = findBalancedConstructorSpans(subClean, 'BoxDecoration');
        if (decSpans.isEmpty) continue;
        final bgMatch = bgContainerRx.firstMatch(decSpans.first.body);
        if (bgMatch == null) continue;

        final bgToken = bgMatch.group(1)!;
        final bgTone = toneMap[bgToken]!;
        final isPastel = bgToken.endsWith('Container');

        for (final widgetCtor in <String>['Text', 'Icon']) {
          for (final wSpan in findBalancedConstructorSpans(span.body, widgetCtor)) {
            for (final fm in fgColorRx.allMatches(wSpan.body)) {
              final fgToken = fm.group(1)!;
              final fgTone = toneMap[fgToken];
              if (fgTone != null && fgTone != bgTone) {
                violations.add(
                  GateViolation(
                    ruleId: 'TOK-12',
                    file: rel,
                    line: lineNumberAtOffset(clean, span.offset + wSpan.offset + fm.start),
                    message:
                        '$widgetCtor color PosColors.$fgToken conflicts with enclosing PosColors.$bgToken container.',
                  ),
                );
              } else if (isPastel && widgetCtor == 'Text' && rawBaseHues.contains(fgToken)) {
                violations.add(
                  GateViolation(
                    ruleId: 'TOK-12',
                    file: rel,
                    line: lineNumberAtOffset(clean, span.offset + wSpan.offset + fm.start),
                    message:
                        'Use PosColors.on${bgToken[0].toUpperCase()}${bgToken.substring(1)} instead of raw PosColors.$fgToken for Text inside PosColors.$bgToken.',
                  ),
                );
              } else if (!isPastel && neutralOnColors.contains(fgToken)) {
                violations.add(
                  GateViolation(
                    ruleId: 'TOK-12',
                    file: rel,
                    line: lineNumberAtOffset(clean, span.offset + wSpan.offset + fm.start),
                    message:
                        'Avoid neutral PosColors.$fgToken inside solid PosColors.$bgToken; use on${bgToken[0].toUpperCase()}${bgToken.substring(1)}.',
                  ),
                );
              }
            }
          }
        }
      }
    }

    final paletteCtorRx = RegExp(r'\b([A-Za-z_][A-Za-z0-9_]*(?:Palette|Tokens|Style))\s*\(');
    final seenCtors = <String>{};
    for (final m in paletteCtorRx.allMatches(clean)) {
      final ctorName = m.group(1)!;
      if (!seenCtors.add(ctorName)) continue;
      for (final span in findBalancedConstructorSpans(clean, ctorName)) {
        checkPaletteSpan(rel, clean, span);
      }
    }

    final semanticBadgeToneRx = RegExp(
      r'\bIconBadgeTone\.(warningSoft|warning|errorSoft|error|successSoft|success)\b',
    );
    final insetToneArgRx = RegExp(r'\btone\s*:');
    for (final span in findBalancedConstructorSpans(clean, 'InsetContainer')) {
      if (insetToneArgRx.hasMatch(span.body)) continue;
      for (final bSpan in findBalancedConstructorSpans(span.body, 'IconBadge')) {
        final bm = semanticBadgeToneRx.firstMatch(bSpan.body);
        if (bm != null) {
          violations.add(
            GateViolation(
              ruleId: 'TOK-12',
              file: rel,
              line: lineNumberAtOffset(clean, span.offset + bSpan.offset + bm.start),
              message:
                  'Neutral InsetContainer wraps semantic IconBadgeTone.${bm.group(1)}; pass a matching tone: to InsetContainer.',
            ),
          );
        }
      }
    }
  }

  finishGate('TOK-12', violations);
}
