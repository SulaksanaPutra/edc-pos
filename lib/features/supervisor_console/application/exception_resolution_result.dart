/// Immutable audited result of an ExceptionEvent resolution attempt (`#68`).
class ExceptionResolutionResult {
  const ExceptionResolutionResult({
    required this.allowed,
    required this.requiresBalancedOffsettingJournal,
    this.errorCode,
    this.supervisorOperatorId,
    this.reasonCode,
    this.reusedIdempotencyKey,
  });

  final bool allowed;
  final bool requiresBalancedOffsettingJournal;
  final String? errorCode;
  final String? supervisorOperatorId;
  final String? reasonCode;
  final String? reusedIdempotencyKey;
}
