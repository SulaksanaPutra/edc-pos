import '../lib/gate_utils.dart';

const String _modeName = r'(?:isSelfCheckout|isGuestSelfCheckout|isReseller|isGuest)\b(?!\s*\()';

final List<RegExp> _rules = <RegExp>[
  RegExp('(?<![\\w)])!\\s*(?:\\w+[?!]?\\.)*$_modeName'),
  RegExp('\\b$_modeName\\s*==\\s*false|\\b$_modeName\\s*!=\\s*true'),
  RegExp(
    r'!=\s*AccessMode\.(?:selfCheckout|reseller)\b|\bAccessMode\.(?:selfCheckout|reseller)\s*!=',
  ),
];

final RegExp _switchRx = RegExp(r'\bswitch\s*\(');
final RegExp _modeCaseRx = RegExp(r'\bAccessMode\.\w+(?:\s*\|\|\s*AccessMode\.\w+)*\s*(?:=>|:)');
final RegExp _catchAllRx = RegExp(r'(?<!\w)_\s*=>|\bdefault\s*:');

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    void report(int offset, String message) => violations.add(
      GateViolation(
        ruleId: 'SEC-10',
        file: rel,
        line: lineNumberAtOffset(code, offset),
        message: message,
      ),
    );

    for (final rule in _rules) {
      for (final match in rule.allMatches(code)) {
        report(
          match.start,
          '"${match.group(0)!.trim()}" opens a feature to every other access mode. '
          'Name who may use it, for example isCashierAdmin or allowedAccessModes.',
        );
      }
    }
    for (final match in _switchRx.allMatches(code)) {
      final body = _switchBody(code, match.end);
      if (_modeCaseRx.hasMatch(body) && _catchAllRx.hasMatch(body)) {
        report(
          match.start,
          'A switch on AccessMode has a catch-all case, so a new mode gets access by accident. '
          'List every mode.',
        );
      }
    }
  }
  finishGate('SEC-10', violations);
}

String _switchBody(String code, int start) {
  final open = code.indexOf('{', start);
  if (open < 0) {
    return '';
  }
  var depth = 0;
  for (var i = open; i < code.length; i++) {
    if (code[i] == '{') {
      depth++;
    } else if (code[i] == '}') {
      depth--;
      if (depth == 0) {
        return code.substring(open, i);
      }
    }
  }
  return code.substring(open);
}
