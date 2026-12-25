import 'dart:io';
import '../lib/gate_utils.dart';

/// TOK-05: aegistill_theme.dart must disable Material 3 surfaceTintColor and elevation on Card/Dialog/BottomSheet.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final rel = 'lib/core/theme/aegistill_theme.dart';
  final file = File('$root/$rel');
  final violations = <GateViolation>[];

  if (!file.existsSync()) {
    finishGate('TOK-05', violations);
  }

  final clean = stripDartCommentsPreservingLines(file.readAsStringSync());
  final requiredThemes = ['CardThemeData', 'DialogThemeData', 'BottomSheetThemeData'];
  for (final themeWidget in requiredThemes) {
    if (!clean.contains(themeWidget)) {
      violations.add(
        GateViolation(
          ruleId: 'TOK-05',
          file: rel,
          line: 1,
          message: 'Missing $themeWidget hardening in aegistill_theme.dart',
        ),
      );
    }
  }
  final tintCount = RegExp(r'surfaceTintColor\s*:\s*Colors\.transparent').allMatches(clean).length;
  if (tintCount < 3) {
    violations.add(
      GateViolation(
        ruleId: 'TOK-05',
        file: rel,
        line: 1,
        message:
            'Expected surfaceTintColor: Colors.transparent on Card, Dialog, and BottomSheet themes (found $tintCount)',
      ),
    );
  }
  if (!RegExp(r'elevation\s*:\s*0(?:\.0)?\b').hasMatch(clean)) {
    violations.add(
      GateViolation(
        ruleId: 'TOK-05',
        file: rel,
        line: 1,
        message: 'Expected elevation: 0 on flat base theme components',
      ),
    );
  }

  finishGate('TOK-05', violations);
}
