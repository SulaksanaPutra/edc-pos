class AttestationResult {
  const AttestationResult({
    required this.isDeviceTrusted,
    required this.isSimBound,
    required this.serverEpochMs,
    required this.deviceClockDriftMs,
    this.failureReason,
  });

  final bool isDeviceTrusted;
  final bool isSimBound;
  final int serverEpochMs;
  final int deviceClockDriftMs;
  final String? failureReason;
}

abstract interface class AttestationPort {
  Future<AttestationResult> verifyIntegrity();
  Future<bool> verifySupervisorOverrideQr(String signedToken);
}
