import '../lib/gate_utils.dart';

final RegExp _classRx = RegExp(r'\bclass\s+(\w+)([^{;]*)\{');
final RegExp _sharedStateNameRx = RegExp(
  r'(?:Coordinator|Guard|Session|SessionContext|Controller|Holder|Notifier|Store)$',
);
final RegExp _mutableFieldRx = RegExp(
  r'^  (?!final\b|static\b|const\b|return\b|late\s+final\b|external\b)(?:late\s+)?(?:var|[A-Za-z]\w*(?:<[^;=()]*>)?\??)\s+_?\w+\s*(?:=(?!>)[^;]*)?;',
  multiLine: true,
);
final RegExp _ownsStateRx = RegExp(r'\bextends\s+(?:ChangeNotifier|State|Bloc|ValueNotifier)\b');
final RegExp _duplicateSessionFieldRx = RegExp(
  r'^\s*(?:ShiftSession|Operator|TerminalConfig)\?\s+(?:activeShift|activeOperator|terminalConfig)\s*(?:;|=)',
  multiLine: true,
);

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  for (final dir in const <String>['lib/core/routing', 'lib/core/utils']) {
    for (final file in listDartFiles(root, dir)) {
      final rel = toRelativePath(root, file.path);
      final code = stripCommentsAndStrings(file.readAsStringSync());
      for (final m in _classRx.allMatches(code)) {
        final className = m.group(1)!;
        final body = code.substring(m.end, matchingCloseIndex(code, m.end - 1));
        final hasSharedState =
            _sharedStateNameRx.hasMatch(className) || _mutableFieldRx.hasMatch(body);
        if (hasSharedState && !_ownsStateRx.hasMatch(m.group(2)!)) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-12',
              file: rel,
              line: lineNumberAtOffset(code, m.start),
              message:
                  'App-wide/cross-route state class "$className" must extend ChangeNotifier (ARCH-12).',
            ),
          );
        }
        if (className.endsWith('SessionContext')) continue;
        for (final field in _duplicateSessionFieldRx.allMatches(body)) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-12',
              file: rel,
              line: lineNumberAtOffset(code, m.end + field.start),
              message:
                  '$className must not duplicate SessionContext fields; delegate to SessionContext (ARCH-12).',
            ),
          );
        }
      }
    }
  }

  finishGate('ARCH-12', violations);
}
