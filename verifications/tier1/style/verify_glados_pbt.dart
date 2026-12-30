import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(
    root,
    'test',
  ).where((f) => normalizePath(f.path).endsWith('_pbt_test.dart')).toList();

  final violations = <GateViolation>[];
  final gladosImportRx = RegExp(r'''import\s+['"]package:glados/glados\.dart['"]\s*;''');
  final flutterTestImportRx = RegExp(
    r'''import\s+['"]package:flutter_test/flutter_test\.dart['"]\s*;''',
  );
  final manualRandomRx = RegExp(r'\bRandom\s*\(');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());

    if (!gladosImportRx.hasMatch(cleaned)) {
      violations.add(
        GateViolation(
          ruleId: 'STY-14',
          file: rel,
          line: 1,
          message:
              'Property-based test files (*_pbt_test.dart) must import package:glados/glados.dart.',
        ),
      );
    }

    final flutterTestMatch = flutterTestImportRx.firstMatch(cleaned);
    if (flutterTestMatch != null) {
      violations.add(
        GateViolation(
          ruleId: 'STY-14',
          file: rel,
          line: lineNumberAtOffset(cleaned, flutterTestMatch.start),
          message:
              'Property-based test files (*_pbt_test.dart) must use package:glados/glados.dart instead of package:flutter_test/flutter_test.dart.',
        ),
      );
    }

    final randomMatch = manualRandomRx.firstMatch(cleaned);
    if (randomMatch != null) {
      violations.add(
        GateViolation(
          ruleId: 'STY-14',
          file: rel,
          line: lineNumberAtOffset(cleaned, randomMatch.start),
          message:
              'Property-based test files (*_pbt_test.dart) must use glados generators instead of manual Random() loops.',
        ),
      );
    }
  }

  finishGate('STY-14', violations);
}
