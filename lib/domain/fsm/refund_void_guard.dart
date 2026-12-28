import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/fsm/payment_leg_fsm.dart';
import 'package:aegistill_mpos/domain/fsm/reversal_action.dart';
import 'package:aegistill_mpos/domain/fsm/reversal_validation_result.dart';

export 'package:aegistill_mpos/domain/fsm/reversal_action.dart';
export 'package:aegistill_mpos/domain/fsm/reversal_validation_result.dart';

final class RefundVoidGuard {
  const RefundVoidGuard._();

  static ReversalAction allowedActionForBatch(BatchStatus batchStatus) {
    return switch (batchStatus) {
      BatchStatus.open => ReversalAction.voidTransaction,
      BatchStatus.settled => ReversalAction.issueRefund,
    };
  }

  static bool isActionEnabled({required BatchStatus batchStatus, required ReversalAction action}) {
    return allowedActionForBatch(batchStatus) == action;
  }

  static ReversalValidationResult validateVoid({
    required ShiftSession shift,
    required PaymentLeg leg,
  }) {
    if (shift.batchStatus != BatchStatus.open) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.voidTransaction,
        errorCode: 'ERR_VOID_BATCH_SETTLED',
        reason: 'Pre-settlement Void is disabled once the batch is SETTLED.',
      );
    }
    if (leg.fsmState == PaymentLegState.settled) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.voidTransaction,
        errorCode: 'ERR_VOID_LEG_IMMUTABLE',
        reason: 'SETTLED payment legs are immutable and cannot be voided.',
      );
    }
    if (leg.fsmState != PaymentLegState.paid) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.voidTransaction,
        errorCode: 'ERR_VOID_INVALID_STATE',
        reason: 'Only PAID legs may be voided in an open batch.',
      );
    }
    if (!PaymentLegFsm.canTransition(
      current: leg.fsmState,
      next: PaymentLegState.reversed,
      currentSeq: leg.serverEventSeq,
      incomingSeq: leg.serverEventSeq + 1,
      batchStatus: shift.batchStatus,
    )) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.voidTransaction,
        errorCode: 'ERR_VOID_FSM_REJECTED',
        reason: 'PaymentLegFsm rejected PAID -> REVERSED transition.',
      );
    }
    return const ReversalValidationResult.allowed(action: ReversalAction.voidTransaction);
  }

  static ReversalValidationResult validateRefund({
    required ShiftSession shift,
    required PaymentLeg leg,
    required Order order,
    required int refundAmountMinor,
  }) {
    if (shift.batchStatus != BatchStatus.settled) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.issueRefund,
        errorCode: 'ERR_REFUND_BATCH_OPEN',
        reason: 'Open batch transactions must use Void instead of Refund.',
      );
    }
    if (leg.fsmState != PaymentLegState.settled) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.issueRefund,
        errorCode: 'ERR_REFUND_LEG_NOT_SETTLED',
        reason: 'Refunds require an immutable SETTLED payment leg.',
      );
    }
    if (refundAmountMinor <= 0) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.issueRefund,
        errorCode: 'ERR_REFUND_AMOUNT_NON_POSITIVE',
        reason: 'Refund amount must be strictly greater than zero.',
      );
    }
    if (refundAmountMinor > order.refundableRemainingMinor) {
      return const ReversalValidationResult.rejected(
        action: ReversalAction.issueRefund,
        errorCode: 'ERR_REFUND_EXCEEDS_REMAINING',
        reason: 'Refund amount exceeds order refundableRemainingMinor.',
      );
    }
    return const ReversalValidationResult.allowed(action: ReversalAction.issueRefund);
  }
}
