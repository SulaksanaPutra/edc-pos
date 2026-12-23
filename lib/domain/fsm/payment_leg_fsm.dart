import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/fsm/fsm_transition_exception.dart';

/// Canonical pure-Dart 10-state monotonic PaymentLeg FSM per
/// `docs/domain-model.md` Section 2.1 and ADR-0004.
final class PaymentLegFsm {
  const PaymentLegFsm._();

  /// Returns the set of states reachable from [state] under the transition
  /// matrix (excluding dynamic batch-status guards).
  static Set<PaymentLegState> permittedNextStates(PaymentLegState state) {
    return switch (state) {
      PaymentLegState.initiated => const <PaymentLegState>{
        PaymentLegState.inFlight,
        PaymentLegState.expired,
      },
      PaymentLegState.inFlight => const <PaymentLegState>{
        PaymentLegState.held,
        PaymentLegState.unknownTimeout,
        PaymentLegState.paid,
        PaymentLegState.failed,
        PaymentLegState.expired,
      },
      PaymentLegState.held => const <PaymentLegState>{
        PaymentLegState.paid,
        PaymentLegState.compensating,
        PaymentLegState.reversed,
      },
      PaymentLegState.unknownTimeout => const <PaymentLegState>{
        PaymentLegState.paid,
        PaymentLegState.compensating,
        PaymentLegState.reversed,
        PaymentLegState.failed,
        PaymentLegState.expired,
      },
      PaymentLegState.compensating => const <PaymentLegState>{
        PaymentLegState.reversed,
        PaymentLegState.failed,
      },
      PaymentLegState.paid => const <PaymentLegState>{
        PaymentLegState.settled,
        PaymentLegState.reversed,
      },
      PaymentLegState.settled ||
      PaymentLegState.reversed ||
      PaymentLegState.failed ||
      PaymentLegState.expired => const <PaymentLegState>{},
    };
  }

  /// Validates whether transitioning [current] -> [next] satisfies:
  /// 1. `current.rank < 100` (terminal states never exit)
  /// 2. `incomingSeq > currentSeq` (rejects stale/out-of-order events)
  /// 3. `next.rank >= current.rank` (strictly non-regressive)
  /// 4. `(current, next)` is in the permitted transition matrix
  /// 5. `PAID -> REVERSED` is allowed only when `batchStatus == BatchStatus.open`.
  static bool canTransition({
    required PaymentLegState current,
    required PaymentLegState next,
    required int currentSeq,
    required int incomingSeq,
    BatchStatus? batchStatus,
  }) {
    if (current.isTerminal) {
      return false;
    }
    if (incomingSeq <= currentSeq) {
      return false;
    }
    if (next.rank < current.rank) {
      return false;
    }

    return switch (current) {
      PaymentLegState.initiated =>
        next == PaymentLegState.inFlight || next == PaymentLegState.expired,
      PaymentLegState.inFlight =>
        next == PaymentLegState.held ||
            next == PaymentLegState.unknownTimeout ||
            next == PaymentLegState.paid ||
            next == PaymentLegState.failed ||
            next == PaymentLegState.expired,
      PaymentLegState.held =>
        next == PaymentLegState.paid ||
            next == PaymentLegState.compensating ||
            next == PaymentLegState.reversed,
      PaymentLegState.unknownTimeout =>
        next == PaymentLegState.paid ||
            next == PaymentLegState.compensating ||
            next == PaymentLegState.reversed ||
            next == PaymentLegState.failed ||
            next == PaymentLegState.expired,
      PaymentLegState.compensating =>
        next == PaymentLegState.reversed || next == PaymentLegState.failed,
      PaymentLegState.paid =>
        next == PaymentLegState.settled ||
            (next == PaymentLegState.reversed && batchStatus == BatchStatus.open),
      PaymentLegState.settled ||
      PaymentLegState.reversed ||
      PaymentLegState.failed ||
      PaymentLegState.expired => false,
    };
  }

  /// Asserts that a transition is valid and throws [FsmTransitionException]
  /// with a diagnostic reason when rejected.
  static void assertTransition({
    required PaymentLegState current,
    required PaymentLegState next,
    required int currentSeq,
    required int incomingSeq,
    BatchStatus? batchStatus,
  }) {
    if (canTransition(
      current: current,
      next: next,
      currentSeq: currentSeq,
      incomingSeq: incomingSeq,
      batchStatus: batchStatus,
    )) {
      return;
    }

    final String reason;
    if (current.isTerminal) {
      reason = 'Terminal state cannot transition to another state.';
    } else if (incomingSeq <= currentSeq) {
      reason = 'Stale or out-of-order event sequence rejected.';
    } else if (next.rank < current.rank) {
      reason = 'Regressive state rank transition rejected.';
    } else if (current == PaymentLegState.paid &&
        next == PaymentLegState.reversed &&
        batchStatus != BatchStatus.open) {
      reason = 'PAID -> REVERSED is only permitted when batchStatus is OPEN.';
    } else {
      reason = 'Transition not permitted by PaymentLegFsm matrix.';
    }

    throw FsmTransitionException(
      message: reason,
      current: current,
      target: next,
      currentSeq: currentSeq,
      incomingSeq: incomingSeq,
      batchStatus: batchStatus,
    );
  }

  /// Applies a validated transition to [leg], returning a new immutable
  /// [PaymentLeg] with updated state, rank, sequence, and server timestamp.
  static PaymentLeg applyTransition({
    required PaymentLeg leg,
    required PaymentLegState next,
    required int incomingSeq,
    required int updatedAtServerMs,
    BatchStatus? batchStatus,
  }) {
    assertTransition(
      current: leg.fsmState,
      next: next,
      currentSeq: leg.serverEventSeq,
      incomingSeq: incomingSeq,
      batchStatus: batchStatus,
    );
    return leg.copyWith(
      fsmState: next,
      fsmRank: next.rank,
      serverEventSeq: incomingSeq,
      updatedAtServerMs: updatedAtServerMs,
    );
  }
}
