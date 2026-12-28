import '../lib/gate_utils.dart';

/// TOK-10: Enforces container-size typography pairing rules from `docs/design/edc_pos_design_system.md`:
/// 1. Bans `displayLg`, `displayLgMobile`, and `headlineLg` inside compact controls, chips, pills,
///    buttons, table rows, and list/product row widgets.
/// 2. Bans mixing `displayLg` / `displayLgMobile` with `headlineLg` in the same widget file.
/// 3. Restricts `PosTypography.overline` (11px) to section-header primitives (`settings_group.dart`).
/// 4. Bans `bodyMd` / `overline` inside button primitives (`primary_button`, `secondary_button`,
///    `destructive_button`).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final compactFiles = <String>{
    'lib/core/ui/primitives/filter_chip.dart',
    'lib/core/ui/primitives/status_pill.dart',
    'lib/core/ui/primitives/segmented_control.dart',
    'lib/core/ui/primitives/primary_button.dart',
    'lib/core/ui/primitives/secondary_button.dart',
    'lib/core/ui/primitives/destructive_button.dart',
    'lib/core/ui/primitives/ledger_table.dart',
    'lib/features/pos_register/presentation/widgets/product_tile.dart',
  };
  final buttonFiles = <String>{
    'lib/core/ui/primitives/primary_button.dart',
    'lib/core/ui/primitives/secondary_button.dart',
    'lib/core/ui/primitives/destructive_button.dart',
  };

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
    final isRowWidget = rel.contains('/presentation/widgets/') && rel.endsWith('_row.dart');
    final isCompact = compactFiles.contains(rel) || isRowWidget;

    if (isCompact) {
      for (final m in largeTypeRx.allMatches(clean)) {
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

    if (buttonFiles.contains(rel)) {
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

    if (rel != 'lib/core/ui/primitives/settings_group.dart') {
      for (final m in overlineRx.allMatches(clean)) {
        violations.add(
          GateViolation(
            ruleId: 'TOK-10',
            file: rel,
            line: lineNumberAtOffset(clean, m.start),
            message:
                'PosTypography.overline (11px) is restricted to SettingsGroup section headers.',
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
