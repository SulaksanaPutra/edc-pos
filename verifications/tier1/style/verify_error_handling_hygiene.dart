import '../lib/gate_utils.dart';

/// STY-10: Bans silent empty `catch (...) {}` blocks across `lib/**` and forbids synchronous
/// `throw` statements inside non-`async*` `Stream<...>` methods (use `Stream.error` or `async*`).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final emptyCatchRx = RegExp(r'\bcatch\s*\([^)]*\)\s*\{\s*\}', multiLine: true);
  final streamSigRx = RegExp(r'^\s*Stream<[^>]+>\s+[a-zA-Z_][a-zA-Z0-9_]*\s*\(');
  final asyncStarRx = RegExp(r'\basync\*');
  final throwRx = RegExp(r'\bthrow\s+');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final m in emptyCatchRx.allMatches(cleaned)) {
      final lineNum = cleaned.substring(0, m.start).split('\n').length;
      violations.add(
        GateViolation(
          ruleId: 'STY-10',
          file: rel,
          line: lineNum,
          message: 'Silent empty catch block swallows errors without telemetry or typed recovery.',
        ),
      );
    }

    final lines = cleaned.split('\n');
    var inSyncStreamMethod = false;
    var braceDepth = 0;
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      if (!inSyncStreamMethod && streamSigRx.hasMatch(line)) {
        final headerWindow = lines.sublist(i, (i + 6).clamp(0, lines.length)).join(' ');
        if (!asyncStarRx.hasMatch(headerWindow) && headerWindow.contains('{')) {
          inSyncStreamMethod = true;
          braceDepth = 0;
        }
      }
      if (inSyncStreamMethod) {
        for (final ch in line.split('')) {
          if (ch == '{') braceDepth++;
          if (ch == '}') braceDepth--;
        }
        if (throwRx.hasMatch(line)) {
          violations.add(
            GateViolation(
              ruleId: 'STY-10',
              file: rel,
              line: i + 1,
              message:
                  'Synchronous `throw` inside Stream-returning method bypasses stream onError handlers (use Stream.error or async*).',
            ),
          );
        }
        if (braceDepth <= 0 && line.contains('}')) {
          inSyncStreamMethod = false;
        }
      }
    }
  }

  finishGate('STY-10', violations);
}
