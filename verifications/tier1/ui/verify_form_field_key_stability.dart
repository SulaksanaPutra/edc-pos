import '../lib/gate_utils.dart';

final RegExp _valueKeyRx = RegExp(r'^(?:const\s+)?ValueKey\s*(<[^()]*>)?\s*\(');
final RegExp _initialValueRx = RegExp(r'\binitialValue\s*:');
final RegExp _volatileNameRx = RegExp('amount|Minor|value|text|qty');
final RegExp _constantRx = RegExp(r'''^(?:'[^'$]*'|"[^"$]*"|\d+)$''');
final RegExp _stableIdRx = RegExp(r'^(?:\w+[!?]?\.)*(?:id|sku|\w*(?:Id|Sku|Index|Key))$');
final RegExp _interpolationRx = RegExp(r'\$\{([^}]*)\}|\$(\w+)');

bool _isStable(String argument) {
  final value = argument.trim().replaceFirst(RegExp(r',$'), '').trim();
  if (_constantRx.hasMatch(value) || _stableIdRx.hasMatch(value)) return true;
  final parts = _interpolationRx.allMatches(value).toList();
  return parts.isNotEmpty &&
      parts.every((m) => _stableIdRx.hasMatch((m.group(1) ?? m.group(2)!).trim()));
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final source = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final span in findBalancedConstructorSpans(source, r'\w*Field')) {
      if (!_initialValueRx.hasMatch(span.body)) continue;
      final key = topLevelNamedArg(span.body, 'key') ?? '';
      final m = _valueKeyRx.firstMatch(key);
      if (m == null) continue;
      final argument = key.substring(m.end, matchingCloseIndex(key, m.end - 1));
      final hasVolatileName = m.group(1) == null && _volatileNameRx.hasMatch(argument);
      if (!hasVolatileName && _isStable(argument)) continue;
      violations.add(
        GateViolation(
          ruleId: 'UI-07',
          file: rel,
          line: lineNumberAtOffset(source, span.offset),
          message:
              'Form field pairs a ValueKey that changes while typing with initialValue (recreates '
              'the field on keystroke); use a stable TextEditingController keyed by entity ID.',
        ),
      );
    }
  }

  finishGate('UI-07', violations);
}
