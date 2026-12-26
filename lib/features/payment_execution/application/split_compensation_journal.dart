import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';

/// Immutable offsetting reversal journal for Split-Tender Leg 2 decline compensation (`#63`).
class SplitCompensationJournal {
  const SplitCompensationJournal({
    required this.legId,
    required this.idempotencyKey,
    required this.amountMinor,
    required this.legState,
    required this.debitClearingMinor,
    required this.creditSalesReversalMinor,
    required this.requiresStuckCompensationException,
  });

  /// Creates the immediate automatic `RELEASE_HOLD` reversal journal (`HELD -> COMPENSATING -> REVERSED`).
  factory SplitCompensationJournal.forReleaseHold({
    required String legId,
    required String idempotencyKey,
    required int amountMinor,
    required bool rollbackSucceeded,
  }) {
    return SplitCompensationJournal(
      legId: legId,
      idempotencyKey: idempotencyKey,
      amountMinor: amountMinor,
      legState: rollbackSucceeded ? PaymentLegState.reversed : PaymentLegState.compensating,
      debitClearingMinor: rollbackSucceeded ? amountMinor : 0,
      creditSalesReversalMinor: rollbackSucceeded ? amountMinor : 0,
      requiresStuckCompensationException: !rollbackSucceeded,
    );
  }

  final String legId;
  final String idempotencyKey;
  final int amountMinor;
  final PaymentLegState legState;
  final int debitClearingMinor;
  final int creditSalesReversalMinor;
  final bool requiresStuckCompensationException;

  bool get isBalanced => debitClearingMinor == creditSalesReversalMinor;

  bool get isRollbackCommitted => legState == PaymentLegState.reversed;
}
