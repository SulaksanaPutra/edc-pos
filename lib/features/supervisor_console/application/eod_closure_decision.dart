/// Immutable result of evaluating EOD shift closure gates and settlement (`#81`).
class EodClosureDecision {
  const EodClosureDecision({
    required this.allowed,
    required this.blockReasonCode,
    required this.settledLegIds,
    required this.priorDropCarryoverMinor,
    required this.walCheckpointed,
  });

  final bool allowed;
  final String blockReasonCode;
  final List<String> settledLegIds;
  final int priorDropCarryoverMinor;
  final bool walCheckpointed;
}
