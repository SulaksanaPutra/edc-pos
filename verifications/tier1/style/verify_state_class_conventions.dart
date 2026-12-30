import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final classDeclRx = RegExp(
    r'^(?:(final|sealed|abstract|base|interface)\s+)*class\s+(\w+)(?:\s+extends\s+(\w+))?',
    multiLine: true,
  );

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.endsWith('_state.dart')) {
      continue;
    }
    final source = file.readAsStringSync();
    for (final m in classDeclRx.allMatches(source)) {
      final line = lineNumberAtOffset(source, m.start);
      final header = m.group(0) ?? '';
      final className = m.group(2) ?? '';
      final superClass = m.group(3) ?? '';
      if (!header.startsWith('final class ') && !header.startsWith('sealed class ')) {
        violations.add(
          GateViolation(
            ruleId: 'STY-17',
            file: rel,
            line: line,
            message: 'State class $className must be declared final class (or sealed class).',
          ),
        );
      }
      if (!header.startsWith('sealed class ') &&
          superClass != 'Equatable' &&
          !source.contains('extends $superClass')) {
        violations.add(
          GateViolation(
            ruleId: 'STY-17',
            file: rel,
            line: line,
            message: 'State class $className must extend Equatable.',
          ),
        );
      }
      if (superClass != 'Equatable' && !header.startsWith('sealed class ')) {
        violations.add(
          GateViolation(
            ruleId: 'STY-17',
            file: rel,
            line: line,
            message: 'State class $className must extend Equatable.',
          ),
        );
      }
    }
  }

  finishGate('STY-17', violations);
}
