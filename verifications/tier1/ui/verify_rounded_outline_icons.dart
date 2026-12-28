import '../lib/gate_utils.dart';

/// UI-10: Enforces rounded outline icons (`LucideIcons.*` from `lucide_icons_flutter`)
/// across all files in `lib/`, banning Material `Icons.*` and `CupertinoIcons.*`.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];
  final bannedIconRx = RegExp(r'\b(?:Icons|CupertinoIcons)\s*\.');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    final lines = cleaned.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final m = bannedIconRx.firstMatch(lines[i]);
      if (m != null) {
        violations.add(
          GateViolation(
            ruleId: 'UI-10',
            file: rel,
            line: i + 1,
            message:
                'Non-rounded-outline icon reference "${m.group(0)}" found. Use LucideIcons.* from package:lucide_icons_flutter/lucide_icons.dart instead.',
          ),
        );
      }
    }
  }

  finishGate('UI-10', violations);
}
