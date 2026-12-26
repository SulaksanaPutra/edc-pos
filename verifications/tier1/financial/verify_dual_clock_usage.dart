import '../lib/gate_utils.dart';

/// FIN-06: Zero DateTime.now() calls in lib/domain/fsm/** or TTL/expiry evaluators (must use DualClock.monotonicMs).
void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/domain'),
    ...listDartFiles(root, 'lib/core/time'),
    ...listDartFiles(root, 'lib/features'),
  ];
  final violations = <GateViolation>[];
  final dateTimeNowRx = RegExp(r'\bDateTime\.(?:now|timestamp)\b');
  final ttlFileRx = RegExp(
    r'(?:fsm|ttl|expiry|timeout|lockout|countdown|offline_queue)',
    caseSensitive: false,
  );

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    final isDomainOrTime = rel.startsWith('lib/domain/') || rel.startsWith('lib/core/time/');
    if (!isDomainOrTime && !ttlFileRx.hasMatch(rel)) continue;

    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (dateTimeNowRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-06',
            file: rel,
            line: i + 1,
            message:
                'DateTime.now() forbidden in FSM/TTL logic (inject DualClock and use monotonicMs)',
          ),
        );
      }
    }
  }

  finishGate('FIN-06', violations);
}
