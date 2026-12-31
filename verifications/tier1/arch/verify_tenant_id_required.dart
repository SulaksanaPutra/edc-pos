import 'dart:io';

import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final violations = <GateViolation>[];
  final tenantEnvRx = RegExp(r'''fromEnvironment\(\s*['"]TENANT_ID['"]([^)]*)\)''');
  final tenantFallbackRx = RegExp(r'''\b\w*tenantId\s*\?\?\s*['"]''', caseSensitive: false);

  for (final file in listDartFiles(root, 'lib')) {
    final rel = toRelativePath(root, file.path);
    final clean = stripDartCommentsPreservingLines(file.readAsStringSync());
    final offsets = <int>[
      for (final m in tenantEnvRx.allMatches(clean))
        if (m.group(1)!.contains('defaultValue')) m.start,
      for (final m in tenantFallbackRx.allMatches(clean)) m.start,
    ];
    for (final offset in offsets) {
      violations.add(
        GateViolation(
          ruleId: 'ARCH-16',
          file: rel,
          line: lineNumberAtOffset(clean, offset),
          message: 'TENANT_ID is mandatory; do not fall back to a default tenant.',
        ),
      );
    }
  }

  const runnerPath = 'tools/run.sh';
  final runner = File('$root/$runnerPath');
  if (runner.existsSync()) {
    final source = runner.readAsStringSync();
    final body = RegExp(
      r'^resolve_env_tenant\(\)\s*\{(.*?)^\}',
      multiLine: true,
      dotAll: true,
    ).firstMatch(source);
    final fallback = body == null
        ? null
        : RegExp(r'''echo\s+['"]?[a-z][a-z0-9_]*['"]?\s*$''', multiLine: true).firstMatch(body[1]!);
    if (body != null && fallback != null) {
      final bodyOffset = body.start + body[0]!.indexOf(body[1]!);
      violations.add(
        GateViolation(
          ruleId: 'ARCH-16',
          file: runnerPath,
          line: lineNumberAtOffset(source, bodyOffset + fallback.start),
          message: 'resolve_env_tenant must fail when TENANT_ID is missing, not print a default.',
        ),
      );
    }
  }

  finishGate('ARCH-16', violations);
}
