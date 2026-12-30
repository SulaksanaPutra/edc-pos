import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final nestedProviderRx = RegExp(
    r'BlocProvider\s*(?:<[^>]+>)?(?:\.value)?\s*\([\s\S]{0,180}?child\s*:\s*BlocProvider\b',
  );

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final source = file.readAsStringSync();
    for (final m in nestedProviderRx.allMatches(source)) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-13',
          file: rel,
          line: lineNumberAtOffset(source, m.start),
          message: 'Use MultiBlocProvider instead of nesting BlocProvider inside child:.',
        ),
      );
    }
  }

  finishGate('ARCH-13', violations);
}
