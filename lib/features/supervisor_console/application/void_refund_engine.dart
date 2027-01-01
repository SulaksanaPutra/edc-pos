import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/features/supervisor_console/application/reversal_execution_result.dart';

final class VoidRefundEngine {
  const VoidRefundEngine({this.maxCardRefundsPerWindow = 3});

  static const String errBatchSettled = 'ERR_BATCH_SETTLED_MUST_REFUND';
  static const String errBatchOpen = 'ERR_BATCH_OPEN_MUST_VOID';
  static const String errConcurrentRefund = 'ERR_CONCURRENT_REFUND_ATTEMPT';
  static const String errExceedsRemaining = 'ERR_EXCEEDS_REFUNDABLE_REMAINING';
  static const String errVelocityExceeded = 'ERR_CARD_REFUND_VELOCITY_EXCEEDED';
  static const String errInvalidAmount = 'ERR_INVALID_REVERSAL_AMOUNT';

  final int maxCardRefundsPerWindow;

  ReversalExecutionResult executeVoid({
    required bool batchOpen,
    required int currentVersion,
    required int originalAmountMinor,
    required int originalTaxMinor,
    int? expectedVersion,
  }) {
    if (!batchOpen) {
      return ReversalExecutionResult(
        accepted: false,
        errorCode: errBatchSettled,
        nextVersion: currentVersion,
        remainingRefundableMinor: originalAmountMinor,
        proRataTaxMinor: 0,
        mdrPenaltyMinor: 0,
      );
    }
    if (expectedVersion != null && expectedVersion != currentVersion) {
      return ReversalExecutionResult(
        accepted: false,
        errorCode: errConcurrentRefund,
        nextVersion: currentVersion,
        remainingRefundableMinor: originalAmountMinor,
        proRataTaxMinor: 0,
        mdrPenaltyMinor: 0,
      );
    }
    if (originalAmountMinor <= 0) {
      return ReversalExecutionResult(
        accepted: false,
        errorCode: errInvalidAmount,
        nextVersion: currentVersion,
        remainingRefundableMinor: originalAmountMinor,
        proRataTaxMinor: 0,
        mdrPenaltyMinor: 0,
      );
    }
    return ReversalExecutionResult(
      accepted: true,
      errorCode: '',
      nextVersion: currentVersion + 1,
      remainingRefundableMinor: 0,
      proRataTaxMinor: originalTaxMinor,
      mdrPenaltyMinor: 0,
    );
  }

  ReversalExecutionResult executeRefund({
    required bool batchOpen,
    required int expectedVersion,
    required int currentVersion,
    required int originalAmountMinor,
    required int originalTaxMinor,
    required int refundableRemainingMinor,
    required int requestedRefundMinor,
    required int recentCardRefundCountInWindow,
    required bool isCardRail,
  }) {
    if (batchOpen) {
      return ReversalExecutionResult(
        accepted: false,
        errorCode: errBatchOpen,
        nextVersion: currentVersion,
        remainingRefundableMinor: refundableRemainingMinor,
        proRataTaxMinor: 0,
        mdrPenaltyMinor: 0,
      );
    }
    if (expectedVersion != currentVersion) {
      return ReversalExecutionResult(
        accepted: false,
        errorCode: errConcurrentRefund,
        nextVersion: currentVersion,
        remainingRefundableMinor: refundableRemainingMinor,
        proRataTaxMinor: 0,
        mdrPenaltyMinor: 0,
      );
    }
    if (isCardRail && recentCardRefundCountInWindow >= maxCardRefundsPerWindow) {
      return ReversalExecutionResult(
        accepted: false,
        errorCode: errVelocityExceeded,
        nextVersion: currentVersion,
        remainingRefundableMinor: refundableRemainingMinor,
        proRataTaxMinor: 0,
        mdrPenaltyMinor: 0,
      );
    }
    if (originalAmountMinor <= 0 ||
        requestedRefundMinor <= 0 ||
        requestedRefundMinor > refundableRemainingMinor) {
      return ReversalExecutionResult(
        accepted: false,
        errorCode: errExceedsRemaining,
        nextVersion: currentVersion,
        remainingRefundableMinor: refundableRemainingMinor,
        proRataTaxMinor: 0,
        mdrPenaltyMinor: 0,
      );
    }
    final alreadyRefundedMinor = originalAmountMinor - refundableRemainingMinor;
    int taxReturnedAt(int refundedMinor) => MoneyRounding.proportionalShare(
      total: originalTaxMinor,
      part: refundedMinor,
      whole: originalAmountMinor,
    );
    final proRataTax =
        taxReturnedAt(alreadyRefundedMinor + requestedRefundMinor) -
        taxReturnedAt(alreadyRefundedMinor);
    return ReversalExecutionResult(
      accepted: true,
      errorCode: '',
      nextVersion: currentVersion + 1,
      remainingRefundableMinor: refundableRemainingMinor - requestedRefundMinor,
      proRataTaxMinor: proRataTax,
      mdrPenaltyMinor: 0,
    );
  }
}
