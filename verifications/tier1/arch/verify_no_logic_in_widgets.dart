import '../lib/gate_utils.dart';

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
      RegExp(
        r'\*\s*0\.11\b|\*\s*11\s*/\s*100\b|\b\w*[tT]ax\w*\s*\*|\*\s*\w*[tT]ax\w*\b|'
        r'\b\w*(?:[tT]otal|[pP]rice|[aA]mount|Minor)\w*\s*\*\s*(?:0?\.\d|\d+\s*/\s*100)',
      ),
      'Inline tax arithmetic in UI widget (must use OrderPricingCalculator)',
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
