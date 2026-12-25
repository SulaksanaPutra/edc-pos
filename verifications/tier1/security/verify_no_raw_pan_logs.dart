import 'dart:io';
import '../lib/gate_utils.dart';

/// SEC-02: Zero raw PAN/CVV/Track-2/PIN logging + mandatory PanMasker.sanitize() in FSM log stream.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final logCallRx = RegExp(r'(?<!void\s)\b(?:debugPrint|print|log|logger\.\w+)\s*\((.*)');
  final sensitiveIdentRx = RegExp(
    r'(?:\$\{?[^}\s]*|\b)(?:pan|cardNumber|cvv|track2|pinBlock|rawPin)\b',
    caseSensitive: false,
  );
  final nonLiteralPrintRx = RegExp(
    r'''(?<!void\s)\b(?:debugPrint|print)\s*\(\s*(?!['"])(?!PanMasker\.sanitize\s*\()''',
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (rel == 'lib/core/utils/pan_masker.dart') continue;
    final lines = stripDartCommentsPreservingLines(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      final m = logCallRx.firstMatch(lines[i]);
      final hasSensitive =
          m != null &&
          sensitiveIdentRx.hasMatch(m.group(1)!) &&
          !lines[i].contains('PanMasker.sanitize(');
      final hasUnsanitizedVarPrint = nonLiteralPrintRx.hasMatch(lines[i]);
      if (hasSensitive || hasUnsanitizedVarPrint) {
        violations.add(
          GateViolation(
            ruleId: 'SEC-02',
            file: rel,
            line: i + 1,
            message:
                'Unmasked sensitive payment credential in log statement (wrap with PanMasker.sanitize)',
          ),
        );
      }
    }
  }

  final fsmLogFile = File(
    '$root/lib/features/chaos_console/presentation/widgets/fsm_log_stream.dart',
  );
  if (fsmLogFile.existsSync()) {
    final clean = stripDartCommentsPreservingLines(fsmLogFile.readAsStringSync());
    if (!clean.contains('PanMasker.sanitize')) {
      violations.add(
        GateViolation(
          ruleId: 'SEC-02',
          file: 'lib/features/chaos_console/presentation/widgets/fsm_log_stream.dart',
          line: 1,
          message: 'AegisFsmLogStream must sanitize every log line with PanMasker.sanitize()',
        ),
      );
    }
  }

  finishGate('SEC-02', violations);
}
