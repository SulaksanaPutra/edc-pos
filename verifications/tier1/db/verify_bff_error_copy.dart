import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final catchRx = RegExp(r'\bon\s+DioException\s+catch\s*\(\s*(\w+)[^)]*\)\s*\{');
  final exceptionParamRx = RegExp(r'\bDioException\??\s+(\w+)');

  for (final file in listDartFiles(root, 'lib/adapters')) {
    final rel = toRelativePath(root, file.path);
    final commentFree = stripDartCommentsPreservingLines(file.readAsStringSync());
    final clean = stripDartStringsPreservingLines(commentFree);
    final scopes = <({String name, int start, int end})>[
      for (final m in catchRx.allMatches(clean))
        (name: m.group(1)!, start: m.end, end: matchingCloseIndex(clean, m.end - 1)),
      for (final function in findFunctions(clean))
        for (final m in exceptionParamRx.allMatches(function.params))
          (name: m.group(1)!, start: function.bodyOffset, end: function.bodyEnd),
    ];
    final offsets = <int>{};
    for (final scope in scopes) {
      final rawMessageRx = RegExp('\\b${scope.name}\\s*\\.\\s*(?:message|toString|error)\\b');
      final interpolationRx = RegExp(
        '\\\$${scope.name}\\b|\\\$\\{\\s*${scope.name}\\s*(?:\\}|\\.\\s*(?:message|toString|error)\\b)',
      );
      for (final hit in rawMessageRx.allMatches(clean.substring(scope.start, scope.end))) {
        offsets.add(scope.start + hit.start);
      }
      for (final hit in interpolationRx.allMatches(commentFree.substring(scope.start, scope.end))) {
        offsets.add(scope.start + hit.start);
      }
    }
    for (final offset in offsets) {
      violations.add(
        GateViolation(
          ruleId: 'DB-10',
          file: rel,
          line: lineNumberAtOffset(clean, offset),
          message:
              'Do not return raw DioException text; it can reach the cashier. Use a plain-language '
              'message.',
        ),
      );
    }
  }

  finishGate('DB-10', violations);
}
