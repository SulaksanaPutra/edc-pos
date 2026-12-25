import '../lib/gate_utils.dart';

/// ARCH-05: UI screens/modals/sheets/drawers must not call Dio, Drift DAOs, SharedPreferences, or raw tax math.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];
  final uiSuffix = RegExp(r'(?:/presentation/|_(screen|modal|sheet|drawer|popover)\.dart$)');
  final forbiddenPatterns = <(RegExp, String)>[
    (RegExp(r'\bDio(?:\.new)?\s*\('), 'Direct Dio HTTP client instantiation in UI widget'),
    (RegExp(r'\bSharedPreferences\b'), 'Direct SharedPreferences access in UI widget'),
    (RegExp(r'package:drift/'), 'Direct Drift database import in UI widget'),
    (
      RegExp(r'\*\s*0\.11\b|\*\s*11\s*/\s*100\b'),
      'Inline PPN 11% tax arithmetic in UI widget (must use CalculateCartTotals usecase)',
    ),
  ];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (!uiSuffix.hasMatch(rel)) continue;
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      for (final (rx, reason) in forbiddenPatterns) {
        if (rx.hasMatch(lines[i])) {
          violations.add(GateViolation(ruleId: 'ARCH-05', file: rel, line: i + 1, message: reason));
        }
      }
    }
  }

  finishGate('ARCH-05', violations);
}
