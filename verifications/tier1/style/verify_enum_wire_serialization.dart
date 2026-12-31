import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final enumRx = RegExp(r'^enum\s+(\w+)', multiLine: true);

  for (final file in listDartFiles(root, 'lib/domain/enums')) {
    final source = file.readAsStringSync();
    for (final m in enumRx.allMatches(source)) {
      final name = m.group(1)!;
      final hasField = source.contains('final String wireValue;');
      final hasLookup = RegExp('static\\s+$name\\??\\s+fromWireValue\\(').hasMatch(source);
      if (hasField && hasLookup) {
        continue;
      }
      violations.add(
        GateViolation(
          ruleId: 'STY-19',
          file: toRelativePath(root, file.path),
          line: lineNumberAtOffset(source, m.start),
          message: 'Enum $name must declare wireValue and static fromWireValue.',
        ),
      );
    }
  }

  finishGate('STY-19', violations);
}
