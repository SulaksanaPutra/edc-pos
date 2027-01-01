import '../lib/gate_utils.dart';

const String _name = r'[\w.?!]*[cC]ommission\w*(?:[?!]?\.\w+)*';

final List<(RegExp, String)> _rules = <(RegExp, String)>[
  (
    RegExp(r'\b\w*[cC]ommission\w*(?:Rate|Percent\w*|BasisPoints|Bps|Ratio)\b'),
    'holds a commission rate',
  ),
  (RegExp('$_name\\s*(?:~/|[*/%+]|-(?!>))'), 'calculates with a commission'),
  (RegExp('(?:~/|[*/%+\\-])=?\\s*(?<![\\w])$_name'), 'calculates with a commission'),
  (
    RegExp(
      r'\b\w*[cC]ommission\w*\s*[=:]\s*(?:const\s+)?(?:Money\s*\(\s*)?(?:0*[1-9]|\w+\.(?:applyBasisPoints|percent\w*)\b)',
    ),
    'sets a commission amount',
  ),
];

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  for (final file in listDartFiles(root, 'lib')) {
    final code = stripCommentsAndStrings(file.readAsStringSync());
    final reportedLines = <int>{};
    for (final (rx, label) in _rules) {
      for (final match in rx.allMatches(code)) {
        final line = lineNumberAtOffset(code, match.start);
        if (reportedLines.add(line)) {
          violations.add(
            GateViolation(
              ruleId: 'FIN-14',
              file: toRelativePath(root, file.path),
              line: line,
              message:
                  '"${match.group(0)!.trim()}" $label. '
                  'The backend decides commission; the app only shows the amount it sends.',
            ),
          );
        }
      }
    }
  }
  finishGate('FIN-14', violations);
}
