/// Immutable outcome of a Void or OCC Refund execution (`#76`).
class ReversalExecutionResult {
  const ReversalExecutionResult({
    required this.accepted,
    required this.errorCode,
    required this.nextVersion,
    required this.remainingRefundableMinor,
    required this.proRataTaxMinor,
    required this.mdrPenaltyMinor,
  });

  final bool accepted;
  final String errorCode;
  final int nextVersion;
  final int remainingRefundableMinor;
  final int proRataTaxMinor;
  final int mdrPenaltyMinor;
}
