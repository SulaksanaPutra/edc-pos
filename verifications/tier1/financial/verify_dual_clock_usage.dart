import '../lib/gate_utils.dart';

void main(List<String> args) {
  final root = resolveProjectRoot(args);
  final files = [
    ...listDartFiles(root, 'lib/domain'),
    ...listDartFiles(root, 'lib/adapters'),
    ...listDartFiles(root, 'lib/core/time'),
    ...listDartFiles(root, 'lib/features'),
  ];
  final violations = <GateViolation>[];
  final dateTimeNowRx = RegExp(r'\bDateTime\.(?:now|timestamp)\b');
  final ttlFileRx = RegExp(
    r'(?:fsm|ttl|expiry|timeout|lockout|countdown|offline_queue)',
    caseSensitive: false,
  );
  const allowedClockAdapters = <String>{'lib/adapters/gateway/system_dual_clock_adapter.dart'};

  for (final file in files) {
    final rel = toRelativePath(root, file.path);
    if (allowedClockAdapters.contains(rel)) continue;
    final layer = sharedLayerPath(rel);
    final isGuardedLayer =
        layer.startsWith('lib/domain/') ||
        layer.startsWith('lib/adapters/') ||
        layer.startsWith('lib/core/time/');
    if (!isGuardedLayer && !ttlFileRx.hasMatch(rel)) continue;

    final lines = stripCommentsAndStrings(file.readAsStringSync()).split('\n');
    for (var i = 0; i < lines.length; i++) {
      if (dateTimeNowRx.hasMatch(lines[i])) {
        violations.add(
          GateViolation(
            ruleId: 'FIN-06',
            file: rel,
            line: i + 1,
            message: 'DateTime.now() forbidden outside SystemDualClock (inject DualClock)',
          ),
        );
      }
    }
  }

  finishGate('FIN-06', violations);
}
