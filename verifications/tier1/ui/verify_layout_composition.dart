import '../lib/gate_utils.dart';

/// UI-12: Enforces standardized UI/UX layout compositions across `lib/features/**`:
/// 1. Bans a floating `IconBadge` stacked directly above a `CalloutBanner`
///    (separated only by optional `SizedBox` spacers), which causes redundant
///    double-icon status layouts. Unify status icon + title + subtitle inside a
///    toned `InsetContainer`, or place `IconBadge` in `ModalSheet.leading:`.
/// 2. Bans raw `AlertDialog(` and `SimpleDialog(` in `lib/features/**` (use `ModalSheet`).
/// 3. Bans raw `ElevatedButton(` and `FilledButton(` in `lib/features/**`
///    (use `PrimaryButton` / `DestructiveButton`).
/// 4. Bans raw `Card(` in `lib/features/**` (use `SurfaceCard` / `InsetContainer`).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib/features');
  final violations = <GateViolation>[];

  final rawDialogRx = RegExp(r'\b(AlertDialog|SimpleDialog)\s*\(');
  final rawButtonRx = RegExp(r'\b(ElevatedButton|FilledButton)\s*\(');
  final rawCardRx = RegExp(r'(?<![A-Za-z0-9_])Card\s*\(');
  final iconBadgeBeforeCalloutRx = RegExp(
    r'IconBadge\s*\([\s\S]{0,400}?\)\s*(?:,\s*)?(?:\)\s*,\s*)?(?:(?:const\s+)?SizedBox\s*\([^)]*\)\s*,\s*)*(?:const\s+)?CalloutBanner\s*\(',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final clean = stripCommentsAndStrings(file.readAsStringSync());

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

    for (final m in rawButtonRx.allMatches(clean)) {
      violations.add(
        GateViolation(
          ruleId: 'UI-12',
          file: rel,
          line: lineNumberAtOffset(clean, m.start),
          message: 'Use PrimaryButton / DestructiveButton instead of raw ${m.group(1)}.',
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
  }

  finishGate('UI-12', violations);
}
