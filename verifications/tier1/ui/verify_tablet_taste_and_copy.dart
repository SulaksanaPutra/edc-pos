import '../lib/gate_utils.dart';

/// UI-08: Enforces tablet UI/UX taste, keyboard inset safety, and copy hygiene:
/// 1. `AegisModalSheet` must handle `viewInsets` so soft keyboards never obscure focused inputs.
/// 2. Cashier & supervisor presentation copy (excluding `chaos_console/` and diagnostics modals)
///    must not expose internal failure codes (`FM-0x`) or storage jargon (`WAL`).
/// 3. `SupervisorConsoleShell` must use `AegisSegmentedControl` for tab uniformity.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final jargonRx = RegExp(r"""(['"])[^'"]*(FM-0\d|\bWAL\b)[^'"]*\1""");

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());

    if (rel == 'lib/core/ui/overlays/aegis_modal_sheet.dart' && !cleaned.contains('viewInsetsOf')) {
      violations.add(
        GateViolation(
          ruleId: 'UI-08',
          file: rel,
          line: 1,
          message:
              'AegisModalSheet must read MediaQuery.viewInsetsOf(context).bottom to prevent soft keyboards from obscuring focused inputs.',
        ),
      );
    }

    if (rel ==
            'lib/features/supervisor_console/presentation/widgets/supervisor_console_shell.dart' &&
        !cleaned.contains('AegisSegmentedControl') &&
        !cleaned.contains('AegisTopStatusBar.supervisorConsole')) {
      violations.add(
        GateViolation(
          ruleId: 'UI-08',
          file: rel,
          line: 1,
          message: 'SupervisorConsoleShell must use AegisSegmentedControl for tab uniformity.',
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
