import '../lib/gate_utils.dart';

/// TOK-09: Enforces standardized icon size tokens (`PosIconSize.*`) across `lib/`,
/// banning raw numeric `size:` literals on `Icon(...)` calls and raw numeric `iconSize:` parameters.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final iconSizeParamRx = RegExp(r'\biconSize\s*:\s*\d+(?:\.\d+)?\b');
  final iconCtorSizeRx = RegExp(r'\bIcon\s*\((?:[^()]|\([^()]*\))*?\bsize\s*:\s*\d+(?:\.\d+)?\b');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/theme/tokens.dart') {
      continue;
    }
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());

    for (final m in iconSizeParamRx.allMatches(cleaned)) {
      final lineNum = cleaned.substring(0, m.start).split('\n').length;
      violations.add(
        GateViolation(
          ruleId: 'TOK-09',
          file: rel,
          line: lineNum,
          message:
              'Raw numeric "${m.group(0)}" found. Use PosIconSize.* from lib/core/theme/tokens.dart instead.',
        ),
      );
    }

    for (final m in iconCtorSizeRx.allMatches(cleaned)) {
      final lineNum = cleaned.substring(0, m.start).split('\n').length;
      final sizeMatch = RegExp(r'\bsize\s*:\s*\d+(?:\.\d+)?\b').firstMatch(m.group(0)!);
      violations.add(
        GateViolation(
          ruleId: 'TOK-09',
          file: rel,
          line: lineNum,
          message:
              'Raw numeric "${sizeMatch?.group(0) ?? 'size'}" on Icon(). Use PosIconSize.* from lib/core/theme/tokens.dart instead.',
        ),
      );
    }
  }

  finishGate('TOK-09', violations);
}
