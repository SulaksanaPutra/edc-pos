import '../lib/gate_utils.dart';

/// FIN-09: Ensures risk/refund/void engines taking `amountMinor` or `requestedRefundMinor`
/// explicitly guard against non-positive values (`<= 0`).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/features/receipt_offline/application'),
    ...listDartFiles(root, 'lib/features/supervisor_console/application'),
  ];
  final violations = <GateViolation>[];
  final targetMethodRx = RegExp(
    r'(evaluateEligibility|executeRefund|executeVoid)\s*\([^)]*(amountMinor|requestedRefundMinor)',
    multiLine: true,
  );
  final nonPosGuardRx = RegExp(r'(amountMinor|requestedRefundMinor)\s*<=\s*0');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final m in targetMethodRx.allMatches(cleaned)) {
      final windowEnd = (m.end + 1800).clamp(0, cleaned.length);
      final snippet = cleaned.substring(m.start, windowEnd);
      if (!nonPosGuardRx.hasMatch(snippet)) {
        final lineNum = cleaned.substring(0, m.start).split('\n').length;
        violations.add(
          GateViolation(
            ruleId: 'FIN-09',
            file: rel,
            line: lineNum,
            message: 'Monetary entrypoint must explicitly reject non-positive amounts (`<= 0`).',
          ),
        );
      }
    }
  }

  finishGate('FIN-09', violations);
}
