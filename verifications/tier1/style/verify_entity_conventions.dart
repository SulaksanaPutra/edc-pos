import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final classDeclRx = RegExp(
    r'^(?:(final|sealed|abstract|base|interface)\s+)*class\s+(\w+)(?:\s+extends\s+(\w+))?',
    multiLine: true,
  );

  for (final file in listDartFiles(root, 'lib/domain/entities')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final m in classDeclRx.allMatches(source)) {
      final line = lineNumberAtOffset(source, m.start);
      final header = m.group(0) ?? '';
      final className = m.group(2) ?? '';
      final superClass = m.group(3) ?? '';
      if (!header.startsWith('final class ')) {
        violations.add(
          GateViolation(
            ruleId: 'STY-18',
            file: rel,
            line: line,
            message: 'Domain entity $className must be declared final class.',
          ),
        );
      }
      if (superClass != 'Equatable') {
        violations.add(
          GateViolation(
            ruleId: 'STY-18',
            file: rel,
            line: line,
            message: 'Domain entity $className must extend Equatable.',
          ),
        );
      }
    }
  }

  finishGate('STY-18', violations);
}
