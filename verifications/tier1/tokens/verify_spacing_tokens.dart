import '../lib/gate_utils.dart';

/// TOK-11: Enforces standardized `Spacing.*` tokens for all visual gaps and padding across `lib/`:
/// 1. Bans raw non-zero numeric literals in `EdgeInsets.all/symmetric/only/fromLTRB(...)`
///    (excluding `scrollPadding` keyboard-clearance arguments).
/// 2. Bans raw non-zero numeric literals in pure gap `SizedBox(width: ...)` / `SizedBox(height: ...)`.
/// 3. Bans raw non-zero numeric literals in `spacing:` / `runSpacing:`.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final edgeInsetsRx = RegExp(
    r'\bEdgeInsets\.(?:all|symmetric|only|fromLTRB)\s*\((?:[^()]|\([^()]*\))*?\)',
  );
  final sizedBoxGapRx = RegExp(
    r'\bSizedBox\s*\(\s*(?:width|height)\s*:\s*(\d+(?:\.\d+)?)\s*,?\s*\)',
  );
  final wrapSpacingRx = RegExp(r'\b(?:runSpacing|spacing)\s*:\s*(\d+(?:\.\d+)?)\b');
  final numericRx = RegExp(r'(?:^|[,(:\s])(\d+(?:\.\d+)?)(?=\s*[,)])');
  final scrollPaddingBeforeRx = RegExp(r'\bscrollPadding\s*[:=]\s*(?:const\s+)?$');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/theme/tokens.dart') {
      continue;
    }
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    for (final m in edgeInsetsRx.allMatches(clean)) {
      final before = clean.substring(m.start > 40 ? m.start - 40 : 0, m.start);
      if (scrollPaddingBeforeRx.hasMatch(before)) {
        continue;
      }
      final body = m.group(0)!;
      final nonZeroNums = numericRx
          .allMatches(body)
          .map((nm) => nm.group(1)!)
          .where((n) => double.tryParse(n) != 0)
          .toList();
      if (nonZeroNums.isNotEmpty) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-11',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'Raw spacing literal(s) ${nonZeroNums.join(', ')} in ${body.replaceAll(RegExp(r'\s+'), ' ')}. Use Spacing.* tokens instead.',
          ),
        );
      }
    }

    for (final m in sizedBoxGapRx.allMatches(clean)) {
      final numStr = m.group(1)!;
      if (double.tryParse(numStr) == 0) {
        continue;
      }
      violations.add(
        GateViolation(
          ruleId: 'TOK-11',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Raw gap literal $numStr in SizedBox gap. Use Spacing.* tokens instead.',
        ),
      );
    }

    for (final m in wrapSpacingRx.allMatches(clean)) {
      final numStr = m.group(1)!;
      if (double.tryParse(numStr) == 0) {
        continue;
      }
      violations.add(
        GateViolation(
          ruleId: 'TOK-11',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Raw literal in "${m.group(0)}". Use Spacing.* tokens instead.',
        ),
      );
    }
  }

  finishGate('TOK-11', violations);
}
