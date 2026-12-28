import '../lib/gate_utils.dart';

/// UI-12: Enforces standardized UI/UX layout compositions across `lib/features/**` and `lib/core/routing/**`:
/// 1. Bans a floating `IconBadge` stacked directly above a `CalloutBanner`
///    (separated only by optional `SizedBox` spacers), which causes redundant
///    double-icon status layouts. Unify status icon + title + subtitle inside a
///    toned `InsetContainer`, or place `IconBadge` in `ModalSheet.leading:`.
/// 2. Bans raw `AlertDialog(`, `SimpleDialog(`, `Dialog(`, `showDialog(`, and
///    `showModalBottomSheet(` in `lib/features/**` (use `ModalSheet` / `SlideOverDrawer`).
/// 3. Bans raw `ElevatedButton(`, `FilledButton(`, and `OutlinedButton(` /
///    `OutlinedButton.icon(` in `lib/features/**` (use `PrimaryButton`,
///    `SecondaryButton`, or `DestructiveButton`).
/// 4. Bans raw `Card(`, `ListTile(`, and `Scaffold(` in `lib/features/**`
///    (use `SurfaceCard` / `InsetContainer`, `KeyValueRow`, and `ResponsiveScaffold`).
/// 5. Bans hand-rolled pill badges via `BoxDecoration(..., borderRadius: Radii.pillRadius)`
///    in `lib/features/**` (use `StatusPill` or `CountBadge`).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/features'),
    ...listDartFiles(root, 'lib/core/routing'),
  ];
  final violations = <GateViolation>[];

  final rawDialogRx = RegExp(r'(?<![A-Za-z0-9_])(AlertDialog|SimpleDialog|Dialog)\s*\(');
  final rawOverlayShowRx = RegExp(r'\b(showDialog|showModalBottomSheet)\s*(?:<[^>]+>)?\s*\(');
  final rawPrimaryButtonRx = RegExp(r'\b(ElevatedButton|FilledButton)(?:\.icon)?\s*\(');
  final rawOutlinedButtonRx = RegExp(r'\bOutlinedButton(?:\.icon)?\s*\(');
  final rawCardRx = RegExp(r'(?<![A-Za-z0-9_])Card\s*\(');
  final rawListTileRx = RegExp(r'(?<![A-Za-z0-9_])ListTile\s*\(');
  final rawScaffoldRx = RegExp(r'(?<![A-Za-z0-9_])Scaffold\s*\(');
  final iconBadgeBeforeCalloutRx = RegExp(
    r'IconBadge\s*\([\s\S]{0,400}?\)\s*(?:,\s*)?(?:\)\s*,\s*)?(?:(?:const\s+)?SizedBox\s*\([^)]*\)\s*,\s*)*(?:const\s+)?CalloutBanner\s*\(',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final isRouting = rel.startsWith('lib/core/routing/');
    final clean = stripCommentsAndStrings(file.readAsStringSync());

    for (final m in rawDialogRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Use shared ModalSheet instead of raw ${m.group(1)}.',
        ),
      );
    }

    for (final m in rawOverlayShowRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Use ModalSheet.show/present, SlideOverDrawer.show, or AnchoredPopover.show/present '
              'instead of raw ${m.group(1)}.',
        ),
      );
    }

    if (isRouting) {
      continue;
    }

    for (final m in iconBadgeBeforeCalloutRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message:
              'Avoid stacking a floating IconBadge directly above CalloutBanner. '
              'Unify status icon, headline, and subtitle inside a toned InsetContainer, '
              'or place IconBadge in ModalSheet.leading.',
        ),
      );
    }

    for (final m in rawPrimaryButtonRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Use PrimaryButton / DestructiveButton instead of raw ${m.group(1)}.',
        ),
      );
    }

    for (final m in rawOutlinedButtonRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Use SecondaryButton instead of raw OutlinedButton.',
        ),
      );
    }

    for (final m in rawCardRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Use SurfaceCard or InsetContainer instead of raw Card.',
        ),
      );
    }

    for (final m in rawListTileRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Use KeyValueRow or a shared row primitive instead of raw ListTile.',
        ),
      );
    }

    for (final m in rawScaffoldRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Use ResponsiveScaffold instead of raw Scaffold in feature views.',
        ),
      );
    }

    for (final span in findBalancedConstructorSpans(clean, 'BoxDecoration')) {
      if (span.body.contains('Radii.pillRadius')) {
        violations.add(
          GateViolation(
            ruleId: 'UI-12',
            file: rel,
            line: lineNumberAtOffset(clean, span.offset),
            message:
                'Use shared StatusPill or CountBadge instead of hand-rolled BoxDecoration with Radii.pillRadius.',
          ),
        );
      }
    }
  }

  finishGate('UI-12', violations);
}
