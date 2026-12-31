import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final emptyCatchRx = RegExp(r'\bcatch\s*\([^)]*\)\s*\{\s*\}', multiLine: true);
  final streamSigRx = RegExp(r'^\s*Stream<[^>]+>\s+[a-zA-Z_][a-zA-Z0-9_]*\s*\(');
  final asyncStarRx = RegExp(r'\basync\*');
  final throwRx = RegExp(r'\bthrow\s+');
  final catchRx = RegExp(
    r'\}\s*(?:on\s+([A-Za-z_][\w.]*(?:<[^{}]*>)?)\s*(?:catch\s*\([^)]*\)\s*)?|catch\s*\([^)]*\)\s*)\{',
  );
  const broadTypes = <String>{'Object', 'Exception', 'Error', 'dynamic'};
  final fallbackReturnRx = RegExp(
    r'''\breturn\s+(?:0(?:\.0)?|null|false|true|Money\.zero|(?:const\s+)?Money\(\s*0\s*\)|['"]\s*['"]|(?:const\s*)?(?:<[^;{}()]*>\s*)?(?:\[\s*\]|\{\s*\}))\s*;\s*$''',
  );
  final surfacesErrorRx = RegExp(
    r'\bthrow\b|\brethrow\b|\baddError\s*\(|\bcompleteError\s*\(|\bErr\b',
  );
  final futureCatchRx = RegExp(r'\.\s*(?:catchError|onError)\s*(?:<[^()]*>)?\s*\(');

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

    final code = stripCommentsAndStrings(file.readAsStringSync());
    final isDatabaseCode = sharedLayerPath(rel).startsWith('lib/adapters/database/');
    for (final match in catchRx.allMatches(code)) {
      final body = _blockBody(code, match.end);
      final isBroad = match.group(1) == null || broadTypes.contains(match.group(1));
      final hidesStorageError = isDatabaseCode && !surfacesErrorRx.hasMatch(body);
      if (hidesStorageError || (isBroad && fallbackReturnRx.hasMatch(body))) {
        violations.add(
          GateViolation(
            ruleId: 'STY-10',
            file: rel,
            line: lineNumberAtOffset(code, match.start),
            message: hidesStorageError
                ? 'Database errors must reach the caller; rethrow or return a typed error.'
                : 'Catch-all block returns a default value that hides the failure.',
          ),
        );
      }
    }
    if (isDatabaseCode) {
      for (final match in futureCatchRx.allMatches(code)) {
        violations.add(
          GateViolation(
            ruleId: 'STY-10',
            file: rel,
            line: lineNumberAtOffset(code, match.start),
            message: 'Use try/catch that rethrows instead of catchError/onError in database code.',
          ),
        );
      }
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

String _blockBody(String code, int start) {
  var depth = 1;
  for (var i = start; i < code.length; i++) {
    if (code[i] == '{') depth++;
    if (code[i] == '}' && --depth == 0) return code.substring(start, i);
  }
  return code.substring(start);
}
