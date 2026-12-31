import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final compactRx = RegExp(
    r'^lib/core/ui/primitives/.*_(?:button|chip|pill|badge|stepper|segmented_control|switch|table|tag)\.dart$|'
    r'/presentation/widgets/.*_(?:row|tile|chip|pill|badge)\.dart$',
  );
  final buttonRx = RegExp(r'^lib/core/ui/primitives/.*_button\.dart$');
  final armRx = RegExp(r'\.(\w+)\s*=>');

  final displayRx = RegExp(r'\bPosTypography\.(displayLg|displayLgMobile)\b');
  final headlineLgRx = RegExp(r'\bPosTypography\.headlineLg\b');
  final largeTypeRx = RegExp(r'\bPosTypography\.(displayLg|displayLgMobile|headlineLg)\b');
  final overlineRx = RegExp(r'\bPosTypography\.overline\b');
  final badButtonTypeRx = RegExp(r'\bPosTypography\.(bodyMd|overline)\b');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/theme/tokens.dart' || rel == 'lib/core/theme/theme.dart') {
      continue;
    }

    final clean = stripCommentsAndStrings(file.readAsStringSync());
    if (compactRx.hasMatch(rel)) {
      for (final m in largeTypeRx.allMatches(clean)) {
        final arms = armRx.allMatches(clean.substring(0, m.start));
        final isHeroBadge =
            rel.endsWith('_badge.dart') && arms.isNotEmpty && arms.last.group(1) == 'hero';
        if (isHeroBadge) continue;
        violations.add(
          GateViolation(
            ruleId: 'TOK-10',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                '${m.group(0)} is disallowed in compact controls/chips/pills/rows. Use titleMd, labelLg, labelMd, or labelSm instead.',
          ),
        );
      }
    }

    if (buttonRx.hasMatch(rel)) {
      for (final m in badButtonTypeRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-10',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                '${m.group(0)} is disallowed in button primitives. Use PosTypography.labelLg (or labelMd for compact actions).',
          ),
        );
      }
    }

    if (rel != 'lib/core/ui/primitives/pos_settings_group.dart') {
      for (final m in overlineRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-10',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'PosTypography.overline (11px) is restricted to PosSettingsGroup section headers.',
          ),
        );
      }
    }

    final displayMatch = displayRx.firstMatch(clean);
    final headlineMatch = headlineLgRx.firstMatch(clean);
    if (displayMatch != null && headlineMatch != null) {
      violations.add(
        GateViolation(
          ruleId: 'TOK-10',
          file: rel,
          line: lineNumberAtOffset(clean, displayMatch.start),
          message:
              'Do not pair ${displayMatch.group(0)} with PosTypography.headlineLg in the same component. Pair displayLg with bodyMd/labelMd instead.',
        ),
      );
    }
  }

  finishGate('TOK-10', violations);
}
