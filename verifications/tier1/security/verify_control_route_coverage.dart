import '../lib/gate_utils.dart';

/// SEC-06: Blocks dead UI controls with empty or comment-only no-op callbacks (single-line and multi-line).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];
  final deadControlRx = RegExp(
    r'(?:\b(?:onPressed|onTap|onChanged)\s*:|:\s*)\s*\([^)]*\)\s*(?:async\s*)?(?:\{\s*(?:;\s*)*\}|=>\s*(?:null|<\s*void\s*>\s*\{\s*\}|\{\s*\}))',
    dotAll: true,
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripDartCommentsPreservingLines(file.readAsStringSync());
    for (final m in deadControlRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'SEC-06',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Dead UI control detected (empty callback). Wire a live BLoC event or route (Anti-Slop C-2)',
        ),
      );
    }
  }

  finishGate('SEC-06', violations);
}
