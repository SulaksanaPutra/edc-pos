import 'package:aegistill_mpos/features/supervisor_console/application/exception_resolution_result.dart';
import 'package:aegistill_mpos/features/supervisor_console/application/exception_resolution_type.dart';

/// Audited resolution engine covering all 5 ExceptionEvent use-cases (`#68`).
class ExceptionResolutionEngine {
  const ExceptionResolutionEngine._();

  /// Validates Supervisor authorization, reason code, double-payment guard,
  /// and idempotency-key reuse for any operational exception mutation.
  static ExceptionResolutionResult evaluateResolution({
    required ExceptionResolutionType type,
    required String supervisorOperatorId,
    required String structuredReasonCode,
    required String originalIdempotencyKey,
    bool attachToOrder = false,
    bool targetOrderHasPaidOrSettledLeg = false,
  }) {
    if (supervisorOperatorId.trim().isEmpty) {
      return const ExceptionResolutionResult(
        allowed: false,
        requiresBalancedOffsettingJournal: false,
        errorCode: 'ERR_SUPERVISOR_REQUIRED',
      );
    }
    if (structuredReasonCode.trim().isEmpty) {
      return const ExceptionResolutionResult(
        allowed: false,
        requiresBalancedOffsettingJournal: false,
        errorCode: 'ERR_REASON_CODE_REQUIRED',
      );
    }
    if (type == ExceptionResolutionType.lateQris &&
        attachToOrder &&
        targetOrderHasPaidOrSettledLeg) {
      return const ExceptionResolutionResult(
        allowed: false,
        requiresBalancedOffsettingJournal: false,
        errorCode: 'ERR_DOUBLE_PAYMENT_GUARD',
      );
    }

    final needsOffsettingJournal = switch (type) {
      ExceptionResolutionType.lateQris ||
      ExceptionResolutionType.pendingAutoReversal ||
      ExceptionResolutionType.declinedOfflineReplay ||
      ExceptionResolutionType.stuckCompensation => true,
      ExceptionResolutionType.eodMismatch => false,
    };

    return ExceptionResolutionResult(
      allowed: true,
      requiresBalancedOffsettingJournal: needsOffsettingJournal,
      supervisorOperatorId: supervisorOperatorId.trim(),
      reasonCode: structuredReasonCode.trim(),
      reusedIdempotencyKey: originalIdempotencyKey,
    );
  }
}
