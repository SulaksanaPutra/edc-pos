import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final classRx = RegExp(
    r'^((?:(?:abstract|final|sealed|base|interface)\s+)*)class\s+(\w+)\s*\{\n(.*?)^\}',
    multiLine: true,
    dotAll: true,
  );
  final memberRx = RegExp(r'^  [A-Za-z_].*$', multiLine: true);

  for (final file in listDartFiles(root, 'lib')) {
    final source = file.readAsStringSync();
    for (final m in classRx.allMatches(source)) {
      final name = m.group(2)!;
      final privateCtorRx = RegExp('^  (?:const )?$name\\._\\(\\);\$');
      final members = memberRx.allMatches(m.group(3)!).map((e) => e.group(0)!).toList();
      final staticOnly =
          members.any((e) => e.startsWith('  static ')) &&
          members.every((e) => e.startsWith('  static ') || privateCtorRx.hasMatch(e));
      if (!staticOnly) {
        continue;
      }
      final isAbstractFinal = m.group(1)!.trim() == 'abstract final';
      if (isAbstractFinal && !members.any(privateCtorRx.hasMatch)) {
        continue;
      }
      violations.add(
        GateViolation(
          ruleId: 'STY-21',
          file: toRelativePath(root, file.path),
          line: lineNumberAtOffset(source, m.start),
          message: 'Static-only class $name must be abstract final with no private constructor.',
        ),
      );
    }
  }

  finishGate('STY-21', violations);
}
