import '../lib/gate_utils.dart';

/// UI-18: Enforces keyboard-inset surface integrity and focus scoping.
///
/// Rules:
/// 1. Bans direct `viewInsets` / `viewInsetsOf` reads in `lib/features/**`
///    (use `FocusScopedKeyboardPadding` from `lib/core/ui/layout/focus_scoped_keyboard_padding.dart`
///    so keyboard insets only shift the pane holding input focus).
/// 2. Bans wrapping a surface container (`DecoratedBox`, `Container`, `Material`)
///    inside `FocusScopedKeyboardPadding` or a keyboard-inset `Padding`/`AnimatedPadding`
///    anywhere in `lib/**` ("surface outside, keyboard inset inside").
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final rawViewInsetsRx = RegExp(r'\bviewInsets(?:Of)?\b');
  final focusScopedWrappingSurfaceRx = RegExp(
    r'\bFocusScopedKeyboardPadding\s*\([^;{}()]*?\bchild\s*:\s*(?:const\s+)?(?:DecoratedBox|Container|Material)\s*\(',
    dotAll: true,
  );
  final paddingInsetWrappingSurfaceRx = RegExp(
    r'\b(?:Animated)?Padding\s*\([^;{}()]*?\bpadding\s*:\s*EdgeInsets\.only\([^)]*(?:keyboardInset|viewInsets)[^)]*\)[^;{}()]*?\bchild\s*:\s*(?:const\s+)?(?:DecoratedBox|Container|Material)\s*\(',
    dotAll: true,
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    if (rel.startsWith('lib/features/')) {
      for (final m in rawViewInsetsRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'UI-18',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Direct `viewInsets`/`viewInsetsOf` read in feature code is forbidden. '
                'Use `FocusScopedKeyboardPadding` inside the panel surface instead.',
          ),
        );
      }
    }

    for (final m in focusScopedWrappingSurfaceRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-18',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Do not wrap a panel surface (DecoratedBox/Container/Material) inside '
              '`FocusScopedKeyboardPadding`; place the surface outside and the keyboard padding inside.',
        ),
      );
    }

    for (final m in paddingInsetWrappingSurfaceRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-18',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Do not wrap a panel surface (DecoratedBox/Container/Material) inside '
              'a keyboard-inset Padding/AnimatedPadding; keep the surface full-height outside.',
        ),
      );
    }
  }

  finishGate('UI-18', violations);
}
