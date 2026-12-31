import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  for (final file in listDartFiles(root, 'lib/features')) {
    final rel = toRelativePath(root, file.path);
    if (!rel.contains('/presentation/')) {
      continue;
    }
    final inScreens = rel.contains('/presentation/screens/');
    final isScreen = rel.endsWith('_screen.dart');
    final isHost = rel.endsWith('_shell.dart') || rel.endsWith('_cockpit.dart');
    if (inScreens == isScreen && !isHost) {
      continue;
    }
    violations.add(
      GateViolation(
        ruleId: 'UI-28',
        file: rel,
        line: 1,
        message: 'Full screens live in presentation/screens/ and are named *_screen.dart.',
      ),
    );
  }

  finishGate('UI-28', violations);
}
