import '../lib/gate_utils.dart';

/// FIN-01: Zero double or num types for monetary fields/parameters (strict int minor units or MoneyIdr).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  // Matches `double` or `num` (nullable or not) followed by a monetary identifier,
  // while explicitly allowing non-money rates/ratios like `taxRate`, `discountPercent`, `mdrRatio`.
  final floatMoneyRx = RegExp(
    r'\b(?:double|num)\??\s+([a-zA-Z0-9_]*(?:amount|price|total|tax|subtotal|discount|float|refunded|balance|fee|mdr|tender|change|cash|harga|bayar|diskon|pajak|kembalian|saldo|biaya)[a-zA-Z0-9_]*)\b',
    caseSensitive: false,
  );
  final allowedRateSuffix = RegExp(r'^(?:taxRate|discountPercent|mdrRatio|mdrPercent)$');
  final typedefFloatMoneyRx = RegExp(
    r'\btypedef\s+([a-zA-Z0-9_]*(?:money|rupiah|idr|amount|price|total|tax|balance|fee|currency)[a-zA-Z0-9_]*)\s*=\s*(?:double|num)\b',
    caseSensitive: false,
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      for (final m in typedefFloatMoneyRx.allMatches(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-01',
            file: rel,
            line: i + 1,
            message:
                'Floating-point monetary typedef "${m.group(1)}" forbidden (use int or MoneyIdr)',
          ),
        );
      }
      for (final m in floatMoneyRx.allMatches(lines[i])) {
        final ident = m.group(1)!;
        if (allowedRateSuffix.hasMatch(ident)) continue;
        violations.add(
          GateViolation(
            ruleId: 'FIN-01',
            file: rel,
            line: i + 1,
            message:
                'Floating-point monetary field "$ident" forbidden (use int minor units or MoneyIdr)',
          ),
        );
      }
    }
  }

  finishGate('FIN-01', violations);
}
