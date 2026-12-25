import '../lib/gate_utils.dart';

/// TOK-08: Enforces intentional light-mode inspector on Screen 06, ← Register back nav, and horizontal scroll on 06B ledger.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features/chaos_console');
  final violations = <GateViolation>[];
  if (files.isEmpty) finishGate('TOK-08', violations);

  var hasBackNav = false;
  var hasHorizontalScroll = false;
  final darkBgRx = RegExp(
    r'0xFF(?:[0-2][0-9A-F])[0-9A-F]{4}|ThemeData\.dark|Brightness\.dark',
    caseSensitive: false,
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripDartCommentsPreservingLines(file.readAsStringSync());
    final lines = clean.split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (darkBgRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-08',
            file: rel,
            line: i + 1,
            message:
                'Screen 06 must stay light-mode (AegisColors.surface / surfaceSubtle); dark theme/hex forbidden',
          ),
        );
      }
    }
    if (clean.contains('Register') &&
        (clean.contains('←') || clean.contains('arrow_back') || clean.contains('arrowLeft'))) {
      hasBackNav = true;
    }
    if (clean.contains('Axis.horizontal')) {
      hasHorizontalScroll = true;
    }
  }

  if (!hasBackNav) {
    violations.add(
      GateViolation(
        ruleId: 'TOK-08',
        file: 'lib/features/chaos_console/',
        line: 1,
        message: 'Screen 06 staging banner must include a "← Register" back navigation control',
      ),
    );
  }
  if (!hasHorizontalScroll) {
    violations.add(
      GateViolation(
        ruleId: 'TOK-08',
        file: 'lib/features/chaos_console/',
        line: 1,
        message:
            'Screen 06B ledger table must be wrapped in horizontal scroll protection (Axis.horizontal)',
      ),
    );
  }

  finishGate('TOK-08', violations);
}
