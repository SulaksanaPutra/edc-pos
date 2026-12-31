import '../lib/gate_utils.dart';

const double _minTouchTarget = 48;

final RegExp _controlFileRx = RegExp(
  r'_(?:button|keypad|stepper|switch|chip|field|control|toggle|checkbox|radio)\.dart$',
);
final RegExp _tapHandlerRx = RegExp(
  r'\b(?:onTap|onPressed|onChanged)\s*:|\b(?:InkWell|InkResponse|GestureDetector|PosPressable)\s*\(',
);
final RegExp _wrapsCallerChildRx = RegExp(
  r'\bfinal\s+(?:Widget\s+child|List<Widget>\s+children)\b',
);
final List<RegExp> _heightRules = <RegExp>[
  RegExp(r'\bminHeight\s*[:=]\s*(\d+(?:\.\d+)?)'),
  RegExp(r'\b(?:minSize|\w*[mM]in\w*(?:Height|Size)|\w*KeyHeight)\s*[:=]\s*(\d+(?:\.\d+)?)'),
  RegExp(r'\bheight\s*[:=]\s*(\d+(?:\.\d+)?)'),
];

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  for (final file in listDartFiles(root, 'lib/core/ui/primitives')) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    final isControl = _controlFileRx.hasMatch(rel);
    if (!isControl && !_tapHandlerRx.hasMatch(code)) continue;

    final heights = _heightRules
        .map((rx) => rx.allMatches(code).map((m) => double.parse(m.group(1)!)).toList())
        .firstWhere((values) => values.isNotEmpty, orElse: () => const <double>[]);
    if (heights.isEmpty) {
      if (!isControl && _wrapsCallerChildRx.hasMatch(code)) continue;
      violations.add(
        GateViolation(
          ruleId: 'TOK-06',
          file: rel,
          line: 1,
          message: 'No explicit height/minHeight >= 48.0 found on tappable primitive',
        ),
      );
      continue;
    }
    final tallest = heights.reduce((a, b) => a > b ? a : b);
    if (tallest < _minTouchTarget) {
      violations.add(
        GateViolation(
          ruleId: 'TOK-06',
          file: rel,
          line: 1,
          message: 'Touch target height $tallest is below the mandatory 48.0dp floor',
        ),
      );
    }
  }

  finishGate('TOK-06', violations);
}
