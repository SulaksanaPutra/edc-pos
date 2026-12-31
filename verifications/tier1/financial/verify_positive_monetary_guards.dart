import '../lib/gate_utils.dart';

final RegExp _entrypointRx = RegExp(
  r'^(?:_?execute|evaluate|authorize|capture|charge|collect|refund|void|reverse|settle|redeem|'
  r'deposit|withdraw|payout|payOut|transfer)(?:[A-Z]\w*)?$',
);
final RegExp _amountParamRx = RegExp(
  r'(?:\b(?:int|Money)\??\s+|\bthis\.|[({,]\s*)(\w*(?:[aA]mount|[rR]equested|[tT]endered)\w*)\s*(?=[,)}=]|$)',
);

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/domain'),
    for (final file in listDartFiles(root, 'lib/features'))
      if (sharedLayerPath(toRelativePath(root, file.path)).contains('/application/')) file,
  ];
  final violations = <GateViolation>[];

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    for (final function in findFunctions(code)) {
      if (!_entrypointRx.hasMatch(function.name)) continue;
      for (final param in _amountParamRx.allMatches(function.params)) {
        final name = param.group(1)!;
        final guardRx = RegExp(
          '\\b$name(?:\\s*\\.\\s*minor)?\\s*<=\\s*0\\b|'
          '!\\s*$name\\s*\\.\\s*isPositive\\b|\\brequirePositive\\s*\\(\\s*$name\\b',
        );
        if (guardRx.hasMatch(function.body)) continue;
        violations.add(
          GateViolation(
            ruleId: 'FIN-09',
            file: rel,
            line: lineNumberAtOffset(code, function.offset),
            message:
                '"${function.name}" must reject non-positive "$name" (`<= 0` or `!isPositive`).',
          ),
        );
      }
    }
  }

  finishGate('FIN-09', violations);
}
