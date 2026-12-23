import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/fsm/payment_leg_fsm.dart';
import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

enum ReversalAction { voidTransaction, issueRefund, none }

@immutable
final class ReversalValidationResult extends Equatable {
  const ReversalValidationResult._({
    required this.isAllowed,
    required this.action,
    this.errorCode,
    this.reason,
  });

  const ReversalValidationResult.allowed({required ReversalAction action})
    : this._(isAllowed: true, action: action);

  const ReversalValidationResult.rejected({
    required ReversalAction action,
    required String errorCode,
    required String reason,
  }) : this._(isAllowed: false, action: action, errorCode: errorCode, reason: reason);

  final bool isAllowed;
  final ReversalAction action;
  final String? errorCode;
  final String? reason;

  @override
  List<Object?> get props => <Object?>[isAllowed, action, errorCode, reason];
}

/// Enforces strict Void vs. Refund mutual exclusion and post-settlement
/// refund bounds per `docs/domain-model.md` Section 3.5 (Law 16) and FIN-07.
final class RefundVoidGuard {
  const RefundVoidGuard._();

  /// Returns the single permitted reversal action for [batchStatus].
  /// Open batches expose Void only; settled batches expose Refund only.
  static ReversalAction allowedActionForBatch(BatchStatus batchStatus) {
    return switch (batchStatus) {
      BatchStatus.open => ReversalAction.voidTransaction,
      BatchStatus.settled => ReversalAction.issueRefund,
    };
  }

  /// Returns true only when [action] matches the mutually exclusive action
  /// allowed for [batchStatus].
  static bool isActionEnabled({required BatchStatus batchStatus, required ReversalAction action}) {
    return allowedActionForBatch(batchStatus) == action;
  }

  /// Validates a pre-settlement Void (`PAID -> REVERSED`) strictly requiring
  /// `shift.batchStatus == BatchStatus.open` and a mutable `PAID` leg.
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

  /// Validates a post-settlement Refund leaving the `SETTLED` leg immutable
  /// and enforcing `0 < refundAmountMinor <= order.refundableRemainingMinor`.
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
