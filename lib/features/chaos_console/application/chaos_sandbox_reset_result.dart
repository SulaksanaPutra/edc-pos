/// Immutable result of resetting the staging sandbox database (`#84`).
class ChaosSandboxResetResult {
  const ChaosSandboxResetResult({
    required this.disarmedFaultCount,
    required this.seedProfile,
    required this.halReset,
    required this.ledgerHeadSequence,
  });

  final int disarmedFaultCount;
  final String seedProfile;
  final bool halReset;
  final int ledgerHeadSequence;
}
