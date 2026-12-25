import '../lib/gate_utils.dart';

/// STY-04: Enforces <= 300 non-blank lines per file and max 1 top-level public type per file
/// (allowing sealed union hierarchies in *_state.dart, *_event.dart, and aegis_failure.dart).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [...listDartFiles(root, 'lib/domain'), ...listDartFiles(root, 'lib/features')];
  final violations = <GateViolation>[];
  final publicTypeRx = RegExp(
    r'^\s*(?:abstract\s+|base\s+|interface\s+|final\s+|sealed\s+)?(?:class|enum|mixin)\s+([A-Z][a-zA-Z0-9_]*)',
    multiLine: true,
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final raw = file.readAsStringSync();
    final nonBlank = raw.split('\n').where((l) => l.trim().isNotEmpty).length;
    if (nonBlank > 300) {
      violations.add(
        GateViolation(
          ruleId: 'STY-04',
          file: rel,
          line: 1,
          message:
              'File has $nonBlank non-blank lines (max 300; split into focused widgets/usecases)',
        ),
      );
    }

    final isUnionFile =
        rel.endsWith('_state.dart') ||
        rel.endsWith('_event.dart') ||
        rel.endsWith('aegis_failure.dart');
    if (!isUnionFile) {
      final clean = stripDartCommentsPreservingLines(raw);
      final publicTypes = publicTypeRx.allMatches(clean).map((m) => m.group(1)!).toList();
      if (publicTypes.length > 1) {
        violations.add(
          GateViolation(
            ruleId: 'STY-04',
            file: rel,
            line: 1,
            message:
                'Multiple top-level public types in one file (${publicTypes.join(', ')}); max 1 public type per file',
          ),
        );
      }
    }
  }

  finishGate('STY-04', violations);
}
