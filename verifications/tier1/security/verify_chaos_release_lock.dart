import '../lib/gate_utils.dart';

/// SEC-07: Any file in `lib/**` checking `ENABLE_CHAOS` MUST also enforce `!kReleaseMode`
/// so a misconfigured `--dart-define=ENABLE_CHAOS=true` can never activate chaos in release builds.
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = listDartFiles(root, 'lib');
  final violations = <GateViolation>[];

  final enableChaosRx = RegExp(r'ENABLE_CHAOS');
  final releaseLockRx = RegExp(r'!\s*kReleaseMode');

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final cleaned = stripDartCommentsPreservingLines(file.readAsStringSync());
    if (enableChaosRx.hasMatch(cleaned) && !releaseLockRx.hasMatch(cleaned)) {
      final m = enableChaosRx.firstMatch(cleaned);
      final lineNum = m == null ? 1 : cleaned.substring(0, m.start).split('\n').length;
      violations.add(
        GateViolation(
          ruleId: 'SEC-07',
          file: rel,
          line: lineNum,
          message:
              'ENABLE_CHAOS check must be paired with `!kReleaseMode` to prevent release-mode chaos activation.',
        ),
      );
    }
  }

  finishGate('SEC-07', violations);
}
