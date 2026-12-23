import '../lib/gate_utils.dart';

/// STY-03: Zero setState() in presentation layer + zero mutable non-final
/// instance fields in domain entities, value objects, BLoC states, and events.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  // 1. Ban setState() across all lib/features/*/presentation/**/*.dart
  final setStateRx = RegExp(r'\bsetState\s*\(');
  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.contains('/presentation/')) continue;
    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (setStateRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'STY-03',
            file: rel,
            line: i + 1,
            message:
                'setState() forbidden in presentation layer '
                '(dispatch BLoC/Cubit events instead)',
          ),
        );
      }
    }
  }

  // 2. Ban mutable instance fields in entities, value_objects, *_state.dart,
  //    and *_event.dart. Explicitly excludes `operator` overrides, getters
  //    (`get props => ...`), and named parameter defaults (`bool clearX = false,`).
  final mutableFieldRx = RegExp(
    r'^\s{2,4}(?!final\b|const\b|static\b|return\b|override\b|@|//)'
    r'[A-Z][a-zA-Z0-9_<>, ?]*\s+(?!operator\b|get\b|set\b)'
    r'[a-z][a-zA-Z0-9_]*\s*(?:=(?!>)|;)',
  );
  final primitiveMutableRx = RegExp(
    r'^\s{2,4}(?:int|bool|String|double|num|var)\??\s+'
    r'(?!operator\b|get\b|set\b)[a-z][a-zA-Z0-9_]*\s*(?:=(?!>)|;)',
  );
  final getterOrArrowRx = RegExp(r'\bget\s+[a-zA-Z_][a-zA-Z0-9_]*\b|=>');
  final paramDefaultLineRx = RegExp(r',\s*$|\)\s*\{?\s*$');

  final immutableTargets = [
    ...listDartFiles(root, 'lib/domain/entities'),
    ...listDartFiles(root, 'lib/domain/value_objects'),
    ...listDartFiles(
      root,
      'lib/features',
    ).where((f) => f.path.endsWith('_state.dart') || f.path.endsWith('_event.dart')),
  ];

  for (final file in immutableTargets) {
    final rel = toRelativePath(root, file.path);
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (getterOrArrowRx.hasMatch(line)) continue;
      if (paramDefaultLineRx.hasMatch(line)) continue;
      if (mutableFieldRx.hasMatch(line) || primitiveMutableRx.hasMatch(line)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-03',
            file: rel,
            line: i + 1,
            message:
                'Mutable field forbidden in entity/value_object/state/event '
                '(must be final)',
          ),
        );
      }
    }
  }

  finishGate('STY-03', violations);
}
