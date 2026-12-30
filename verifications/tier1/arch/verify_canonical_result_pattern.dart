import 'dart:io';

import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final canonicalPath = 'lib/domain/value_objects/result.dart';
  final canonicalFile = File('$root/$canonicalPath');

  if (!canonicalFile.existsSync()) {
    violations.add(
      GateViolation(
        ruleId: 'ARCH-11',
        file: 'lib/domain/value_objects/result.dart',
        line: 1,
        message: 'Missing canonical sealed class Result<T> value object (ARCH-11).',
      ),
    );
  } else {
    final canonicalSrc = stripDartCommentsPreservingLines(canonicalFile.readAsStringSync());
    final hasSealedResult = RegExp(r'\bsealed\s+class\s+Result<\s*T\s*>').hasMatch(canonicalSrc);
    final hasOk = RegExp(
      r'\bfinal\s+class\s+Ok<\s*T\s*>\s+extends\s+Result<\s*T\s*>',
    ).hasMatch(canonicalSrc);
    final hasErr = RegExp(
      r'\bfinal\s+class\s+Err<\s*T\s*>\s+extends\s+Result<\s*T\s*>',
    ).hasMatch(canonicalSrc);
    final hasResultError = RegExp(r'\bfinal\s+class\s+ResultError\b').hasMatch(canonicalSrc);
    if (!hasSealedResult || !hasOk || !hasErr || !hasResultError) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-11',
          file: 'lib/domain/value_objects/result.dart',
          line: 1,
          message:
              'Canonical result.dart must declare sealed class Result<T>, Ok<T>, Err<T>, and ResultError (ARCH-11).',
        ),
      );
    }
  }

  final sealedResultRx = RegExp(r'\bsealed\s+class\s+([A-Za-z0-9_]+Result)\b');
  final genericResultClassRx = RegExp(r'\bclass\s+([A-Za-z0-9_]+Result)<\s*[A-Za-z0-9_]+\s*>');

  for (final dir in const <String>['lib/ports', 'lib/domain']) {
    for (final file in listDartFiles(root, dir)) {
      final rel = toRelativePath(root, file.path);
      if (rel == canonicalPath) continue;

      final stripped = stripDartCommentsPreservingLines(file.readAsStringSync());
      final lines = stripped.split('\n');

      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        final sealedMatch = sealedResultRx.firstMatch(line);
        if (sealedMatch != null) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-11',
              file: rel,
              line: i + 1,
              message:
                  'Disallowed bespoke sealed result "${sealedMatch.group(1)}"; use canonical Result<T> from lib/domain/value_objects/result.dart (ARCH-11).',
            ),
          );
          continue;
        }
        final genericMatch = genericResultClassRx.firstMatch(line);
        if (genericMatch != null && !line.contains('sealed ')) {
          violations.add(
            GateViolation(
              ruleId: 'ARCH-11',
              file: rel,
              line: i + 1,
              message:
                  'Disallowed non-sealed generic result "${genericMatch.group(1)}<T>"; use canonical Result<T> from lib/domain/value_objects/result.dart (ARCH-11).',
            ),
          );
        }
      }
    }
  }

  finishGate('ARCH-11', violations);
}
