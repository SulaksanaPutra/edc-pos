import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final jargonRx = RegExp(r"""(['"])[^'"]*(FM-0\d|\bWAL\b)[^'"]*\1""");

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

    final isUserFacingPresentation =
        (rel.startsWith('lib/features/receipt_offline/presentation/') ||
            rel.startsWith('lib/features/payment_execution/presentation/') ||
            rel.startsWith('lib/features/supervisor_console/presentation/')) &&
        !rel.contains('terminal_health');

    if (isUserFacingPresentation) {
      for (final m in jargonRx.allMatches(cleaned)) {
        final lineNum = cleaned.substring(0, m.start).split('\n').length;
        violations.add(
          GateViolation(
            ruleId: 'UI-08',
            file: rel,
            line: lineNum,
            message:
                'User-facing UI string contains internal engineering jargon (${m.group(2)}); replace with concise store-operator copy.',
          ),
        );
      }
    }
  }

  finishGate('UI-08', violations);
}
