import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final rawViewInsetsRx = RegExp(r'\bviewInsets(?:Of)?\b');
  final surfaceRx = RegExp(
    r'^(?:const\s+)?(?:DecoratedBox|Container|Material|PosSurfaceCard)\s*\(',
  );
  final keyboardInsetRx = RegExp(r'\b(?:keyboardInset|viewInsets)');
  final paddingInsetWrappingSurfaceRx = RegExp(
    r'\b(?:Animated)?Padding\s*\([^;{}()]*?\bpadding\s*:\s*EdgeInsets\.only\([^)]*(?:keyboardInset|viewInsets)[^)]*\)[^;{}()]*?\bchild\s*:\s*(?:const\s+)?(?:DecoratedBox|Container|Material)\s*\(',
    dotAll: true,
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    if (sharedLayerPath(rel).startsWith('lib/features/')) {
      for (final m in rawViewInsetsRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-18',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Direct `viewInsets`/`viewInsetsOf` read in feature code is forbidden. '
                'Use `PosFocusScopedKeyboardPadding` inside the panel surface instead.',
          ),
        );
      }
    }

    for (final span in findBalancedConstructorSpans(clean, '(?:Pos)?FocusScopedKeyboardPadding')) {
      if (!surfaceRx.hasMatch(topLevelNamedArg(span.body, 'child') ?? '')) continue;
      violations.add(
        GateViolation(
          ruleId: 'UI-18',
          file: rel,
          line: lineNumberAtOffset(clean, span.offset),
          message:
              'Do not wrap a panel surface (DecoratedBox/Container/Material) inside '
              '`PosFocusScopedKeyboardPadding`; place the surface outside and the keyboard padding inside.',
        ),
      );
    }

    final insetPaddings = <int>{
      for (final m in paddingInsetWrappingSurfaceRx.allMatches(clean)) m.start,
      for (final span in findBalancedConstructorSpans(clean, '(?:Animated)?Padding'))
        if (keyboardInsetRx.hasMatch(topLevelNamedArg(span.body, 'padding') ?? '') &&
            surfaceRx.hasMatch(topLevelNamedArg(span.body, 'child') ?? ''))
          span.offset,
    };
    for (final offset in insetPaddings) {
      violations.add(
        GateViolation(
          ruleId: 'UI-18',
          file: rel,
          line: lineNumberAtOffset(clean, offset),
          message:
              'Do not wrap a panel surface (DecoratedBox/Container/Material) inside '
              'a keyboard-inset Padding/AnimatedPadding; keep the surface full-height outside.',
        ),
      );
    }
  }

  finishGate('UI-18', violations);
}
