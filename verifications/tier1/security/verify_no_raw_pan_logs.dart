import '../lib/gate_utils.dart';

final RegExp _logCallRx = RegExp(
  r'(?<!void\s)(?<![\w$])(?:debugPrint|print|log|_?logger\.\w+|developer\.log|(?:stdout|stderr)\.write\w*)\s*\(',
);
final RegExp _sensitiveRx = RegExp(
  r'(?:\b|_|\$)(?:raw|full|clear|plain|unmasked|card|entered)?_?(?:pan|pin)\b|'
  r'\w*(?:card_?number|account_?number|cvv|cvc|track_?(?:\d|data)|pin_?block|raw_?pin|pin_?code)\w*',
  caseSensitive: false,
);
final RegExp _sanitizerRx = RegExp(r'\bPanMasker\s*\.\s*sanitize\s*\(');
final RegExp _nonLiteralPrintRx = RegExp(
  r'''(?<!void\s)\b(?:debugPrint|print)\s*\(\s*(?!['"])(?!PanMasker\.sanitize\s*\()''',
);
final RegExp _logWidgetRx = RegExp(
  r'/presentation/.*_log_(?:stream|view|viewer|panel|list)\.dart$',
);

String _withoutSanitizedParts(String text) {
  var result = text;
  for (var m = _sanitizerRx.firstMatch(result); m != null; m = _sanitizerRx.firstMatch(result)) {
    final end = matchingCloseIndex(result, m.end - 1);
    result = result.replaceRange(m.start, end < result.length ? end + 1 : end, '');
  }
  return result;
}

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/utils/pan_masker.dart') continue;
    final source = stripDartCommentsPreservingLines(file.readAsStringSync());
    final code = stripDartStringsPreservingLines(source);
    final offsets = <int>{
      for (final m in _nonLiteralPrintRx.allMatches(source)) m.start,
      for (final m in _logCallRx.allMatches(code))
        if (_sensitiveRx.hasMatch(
          _withoutSanitizedParts(source.substring(m.end, matchingCloseIndex(code, m.end - 1))),
        ))
          m.start,
    };
    for (final offset in offsets) {
      violations.add(
        GateViolation(
          ruleId: 'SEC-02',
          file: rel,
          line: lineNumberAtOffset(source, offset),
          message:
              'Unmasked sensitive payment credential in log statement (wrap with PanMasker.sanitize)',
        ),
      );
    }
    if (_logWidgetRx.hasMatch(rel) && !_sanitizerRx.hasMatch(code)) {
      violations.add(
        GateViolation(
          ruleId: 'SEC-02',
          file: rel,
          line: 1,
          message: 'Log viewers must sanitize every line with PanMasker.sanitize()',
        ),
      );
    }
  }

  finishGate('SEC-02', violations);
}
