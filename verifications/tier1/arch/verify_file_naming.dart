import '../lib/gate_utils.dart';

/// ARCH-07: Enforces strict snake_case and mandatory role suffixes in
/// domain/financial/, features/, ports/, and adapters/.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final snakeCase = RegExp(r'^[a-z0-9_]+\.dart$');

  void checkDir(String subDir, RegExp suffixRx, String expectedDesc) {
    for (final file in listDartFiles(root, subDir)) {
      final rel = toRelativePath(root, file.path);
      final name = rel.split('/').last;
      if (!snakeCase.hasMatch(name)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-07',
            file: rel,
            line: 1,
            message: 'Filename must be snake_case',
          ),
        );
        continue;
      }
      if (!suffixRx.hasMatch(name)) {
        violations.add(
          GateViolation(
            ruleId: 'ARCH-07',
            file: rel,
            line: 1,
            message: 'Filename "$name" violates mandatory suffix ($expectedDesc)',
          ),
        );
      }
    }
  }

  checkDir('lib/ports', RegExp(r'_port\.dart$'), '*_port.dart');
  checkDir(
    'lib/adapters',
    RegExp(
      r'_(adapter|mapper|dao|table|tables|database|seed|exceptions|dto|'
      r'client)\.dart$',
    ),
    '*_adapter/_mapper/_dao/_table(s)/_database/_seed/_exceptions/_dto/'
        '_client.dart',
  );
  checkDir(
    'lib/domain/financial',
    RegExp(
      r'_(calculator|rounding|service|engine|formatter|breakdown|policy|'
      r'validator|rules)\.dart$',
    ),
    '*_calculator/_rounding/_service/_engine/_formatter/_breakdown/_policy/'
        '_validator/_rules.dart (put constants/invariants in '
        'lib/core/constants/)',
  );

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    final name = rel.split('/').last;
    if (!snakeCase.hasMatch(name)) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-07',
          file: rel,
          line: 1,
          message: 'Filename must be snake_case',
        ),
      );
      continue;
    }
    if (rel.contains('/presentation/screens/') &&
        !RegExp(r'_(screen|modal|sheet|drawer|popover)\.dart$').hasMatch(name)) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-07',
          file: rel,
          line: 1,
          message:
              'Screen file must end with '
              '_screen/_modal/_sheet/_drawer/_popover.dart',
        ),
      );
    }
    if (rel.contains('/presentation/bloc/') &&
        !RegExp(r'_(bloc|cubit|event|state)\.dart$').hasMatch(name)) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-07',
          file: rel,
          line: 1,
          message: 'BLoC file must end with _bloc/_cubit/_event/_state.dart',
        ),
      );
    }
  }

  finishGate('ARCH-07', violations);
}
