import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  void scan(String dir, RegExp pattern, String message, {bool Function(String)? skip}) {
    for (final file in listDartFiles(root, dir)) {
      final rel = toRelativePath(root, file.path);
      if (skip != null && skip(rel)) {
        continue;
      }
      final source = file.readAsStringSync();
      for (final m in pattern.allMatches(source)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-13',
            file: rel,
            line: lineNumberAtOffset(source, m.start),
            message: message,
          ),
        );
      }
    }
  }

  scan('lib', RegExp(r'\bListenableBuilder\('), 'Use AnimatedBuilder.');
  scan(
    'lib',
    RegExp(r'\bBoxShadow\('),
    'Use a PosShadows.* token.',
    skip: (rel) => rel == 'lib/core/theme/tokens.dart',
  );
  final transitionRx = RegExp(
    r'(?:\b(?:duration|transitionDuration|reverseDuration|reverseTransitionDuration)\s*:|_(?:enter|exit)Duration\s*=)\s*(?:const\s+)?Duration\(',
  );
  for (final dir in const <String>[
    'lib/core/routing',
    'lib/core/ui/overlays',
    'lib/core/ui/shells',
    'lib/features',
    'lib/tenants',
  ]) {
    scan(
      dir,
      transitionRx,
      'Use a Motion.* duration token.',
      skip: (rel) =>
          rel.contains('chaos_console/') ||
          !rel.contains('/presentation/') && rel.startsWith('lib/features/'),
    );
  }

  finishGate('TOK-13', violations);
}
