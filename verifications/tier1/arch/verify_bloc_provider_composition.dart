import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final providerRx = RegExp(r'(?<!\w)BlocProvider\s*(?:<[^()]*?>)?(?:\.value)?\s*\(');
  final nestedChildRx = RegExp(r'^(?:const\s+)?BlocProvider\b');

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final code = stripCommentsAndStrings(file.readAsStringSync());
    for (final m in providerRx.allMatches(code)) {
      final body = code.substring(m.end, matchingCloseIndex(code, m.end - 1));
      if (!nestedChildRx.hasMatch(topLevelNamedArg(body, 'child') ?? '')) continue;
      violations.add(
        GateViolation(
          ruleId: 'ARCH-13',
          file: rel,
          line: lineNumberAtOffset(code, m.start),
          message: 'Use MultiBlocProvider instead of nesting BlocProvider inside child:.',
        ),
      );
    }
  }

  finishGate('ARCH-13', violations);
}
