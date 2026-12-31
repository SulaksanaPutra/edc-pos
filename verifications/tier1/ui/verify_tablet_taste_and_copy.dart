import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final internalCodeRx = RegExp(r'FM-0\d|\bWAL\b');
  final technicalWordRx = RegExp(
    r'\bleg \d\b|\b(?:webhook|settlement|intent|gateway)s?\b',
    caseSensitive: false,
  );
  final copyRx = RegExp(r'[A-Za-z] +[A-Za-z0-9]|^[A-Z][a-z]+$');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());

    if (rel == 'lib/core/ui/overlays/pos_modal_sheet.dart' && !cleaned.contains('viewInsetsOf')) {
      violations.add(
        GateViolation(
          ruleId: 'UI-08',
          file: rel,
          line: 1,
          message:
              'PosModalSheet must read MediaQuery.viewInsetsOf(context).bottom to prevent soft keyboards from obscuring focused inputs.',
        ),
      );
    }

    if (rel ==
            'lib/features/supervisor_console/presentation/screens/supervisor_console_screen.dart' &&
        !cleaned.contains('PosSegmentedControl') &&
        !cleaned.contains('PosTopStatusBar.supervisorConsole')) {
      violations.add(
        GateViolation(
          ruleId: 'UI-08',
          file: rel,
          line: 1,
          message: 'SupervisorConsoleScreen must use PosSegmentedControl for tab uniformity.',
        ),
      );
    }

    final shared = sharedLayerPath(rel);
    final isUserFacing =
        !rel.startsWith('lib/features/chaos_console/') &&
        (RegExp(r'^lib/features/[^/]+/presentation/').hasMatch(shared) ||
            rel.startsWith('lib/core/copy/') ||
            rel.startsWith('lib/core/routing/') ||
            rel.startsWith('lib/core/ui/') ||
            rel.startsWith('lib/tenants/'));
    if (!isUserFacing) continue;

    for (final m in dartStringLiteralRx.allMatches(cleaned)) {
      final literal = m.group(1) ?? m.group(2)!;
      final hit =
          internalCodeRx.firstMatch(literal) ??
          (copyRx.hasMatch(literal) && !isTechnicalLiteral(cleaned, m.start)
              ? technicalWordRx.firstMatch(literal)
              : null);
      if (hit == null) continue;
      violations.add(
        GateViolation(
          ruleId: 'UI-08',
          file: rel,
          line: lineNumberAtOffset(cleaned, m.start),
          message:
              'User-facing UI string contains internal engineering jargon (${hit.group(0)}); replace with concise store-operator copy.',
        ),
      );
    }
  }

  finishGate('UI-08', violations);
}
