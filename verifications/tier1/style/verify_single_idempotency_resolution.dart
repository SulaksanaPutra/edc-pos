import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];

  final keyValueRx = RegExp(
    r'''(?:['"](?:idempotencyKey|idempotency_key|Idempotency-Key)['"]|\bidempotencyKeyHeader)\s*:\s*''',
  );
  final singleValueRx = RegExp(r'^_?[a-z]\w*(?:\.\w+)*$');
  final resolverRx = RegExp(
    r'\b_?(?:resolve|mint|generate|create|new|next)\w*Key\w*\s*\(|\.v[47]\s*\(',
  );

  for (final file in listDartFiles(root, 'lib/adapters')) {
    final rel = toRelativePath(root, file.path);
    final source = stripDartCommentsPreservingLines(file.readAsStringSync());
    final code = stripDartStringsPreservingLines(source);
    final offsets = <int>{};
    for (final m in keyValueRx.allMatches(source)) {
      final rest = code.substring(m.end);
      final value = rest.substring(0, _valueEnd(rest)).trim();
      if (!singleValueRx.hasMatch(value)) offsets.add(m.start);
    }
    if (sharedLayerPath(rel).startsWith('lib/adapters/gateway/')) {
      for (final function in findFunctions(code)) {
        final resolvers = resolverRx.allMatches(function.body).toList();
        if (resolvers.length > 1 &&
            keyValueRx.hasMatch(source.substring(function.bodyOffset, function.bodyEnd))) {
          offsets.add(function.bodyOffset + resolvers[1].start);
        }
      }
    }
    for (final offset in offsets) {
      violations.add(
        GateViolation(
          ruleId: 'STY-12',
          file: rel,
          line: lineNumberAtOffset(source, offset),
          message:
              'Resolve idempotencyKey once into a local variable and pass the same value to both header and body.',
        ),
      );
    }
  }

  finishGate('STY-12', violations);
}

int _valueEnd(String text) {
  var depth = 0;
  for (var i = 0; i < text.length; i++) {
    final ch = text[i];
    if (ch == '(' || ch == '[' || ch == '{') depth++;
    if (ch == ')' || ch == ']' || ch == '}') depth--;
    if (depth < 0 || (depth == 0 && (ch == ',' || ch == ';'))) return i;
  }
  return text.length;
}
