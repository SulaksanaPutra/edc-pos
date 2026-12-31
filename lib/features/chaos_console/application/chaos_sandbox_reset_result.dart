final class ChaosSandboxResetResult {
  const ChaosSandboxResetResult({
    required this.disarmedFaultCount,
    required this.halReset,
    required this.ledgerHeadSequence,
  });

  final int disarmedFaultCount;
  final bool halReset;
  final int ledgerHeadSequence;
}
