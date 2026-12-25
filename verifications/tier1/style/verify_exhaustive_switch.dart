import '../lib/gate_utils.dart';

/// STY-06: Bans `default:` in switch statements under lib/domain/** and lib/features/**
/// so Dart 3 enforces compile-time exhaustiveness on all enums and sealed classes.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/features')];
  final violations = <GateViolation>[];
  final defaultCaseRx = RegExp(r'(?:^|[\s{;])(?:default\s*:|_\s*=>)');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (defaultCaseRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'STY-06',
            file: rel,
            line: i + 1,
            message:
                'switch default: branch forbidden (enumerate all enum/sealed cases for Dart 3 exhaustiveness)',
          ),
        );
      }
    }
  }

  finishGate('STY-06', violations);
}
