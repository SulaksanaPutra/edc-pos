import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/fsm/refund_void_guard.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';
import 'package:pos/features/supervisor_console/application/reversal_plan.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class OrderReversalPlanner {
  const OrderReversalPlanner({
    required WalRepositoryPort walRepository,
    required OrderReversalPort reversals,
    required DualClock clock,
  }) : _walRepository = walRepository,
       _reversals = reversals,
       _clock = clock;

  final WalRepositoryPort _walRepository;
  final OrderReversalPort _reversals;
  final DualClock _clock;

  Future<ReversalPlan?> plan(String orderId) async {
    final order = await _walRepository.getOrderById(orderId);
    final shift = await _reversals.getShiftOfOrder(orderId);
    if (order == null || shift == null) {
      return null;
    }
    final refunds = await _reversals.getRefundsForOrder(orderId);
    final request = await _findOpenRequest(orderId, refunds);
    final action = RefundVoidGuard.allowedActionForBatch(shift.batchStatus);
    final isVoid = action == ReversalAction.voidTransaction;
    final canReverse =
        order.status == OrderStatus.paid ||
        (!isVoid && order.status == OrderStatus.partiallyRefunded);
    if (!canReverse) {
      return null;
    }
    final zero = Money.zero(order.totalMinor.currency);
    Money leftOf(String? legId, Money paid) => refunds
        .where((refund) => refund.paymentLegId == legId)
        .fold(paid, (left, refund) => left - refund.amountMinor);

    final returnable = <ReversalPart>[];
    for (final leg in await _walRepository.getLegsForOrder(orderId)) {
      if (leg.fsmState != PaymentLegState.paid && leg.fsmState != PaymentLegState.settled) {
        continue;
      }
      final left = leftOf(leg.id, leg.amountMinor);
      if (!left.isPositive) {
        continue;
      }
      final check = isVoid
          ? RefundVoidGuard.validateVoid(shift: shift, leg: leg)
          : RefundVoidGuard.validateRefund(
              shift: shift,
              leg: leg,
              order: order,
              refundAmountMinor: left,
            );
      if (!check.isAllowed) {
        return null;
      }
      returnable.add(ReversalPart(leg: leg, amount: left));
    }
    final credit = leftOf(null, order.depositPaidMinor ?? zero);
    if (credit.isPositive) {
      returnable.add(ReversalPart(amount: credit));
    }
    if (returnable.isEmpty && !isVoid) {
      return null;
    }
    return ReversalPlan(
      order: order,
      action: action,
      returnable: returnable,
      unansweredRefund: isVoid ? null : request,
      needsCardActivityCheck: !isVoid && await _hasManyCardRefunds(returnable),
    );
  }

  Future<ExceptionEvent?> _findOpenRequest(String orderId, List<RefundRecord> refunds) async {
    final open = await _walRepository.getOpenExceptions();
    final requests = open.where(
      (event) => event.type == ExceptionType.pendingAutoReversal && event.orderId == orderId,
    );
    ExceptionEvent? unanswered;
    for (final request in requests) {
      final saved = refunds
          .where(
            (refund) =>
                refund.idempotencyKey == request.id ||
                refund.idempotencyKey.startsWith('${request.id}:'),
          )
          .firstOrNull;
      if (saved == null) {
        unanswered ??= request;
        continue;
      }
      await _walRepository.saveExceptionEvent(
        request.copyWith(
          status: ExceptionStatus.refunded,
          resolvedBySupervisorId: saved.authorizedBySupervisorId,
          resolvedAtServerMs: _clock.serverSyncedMs,
        ),
      );
    }
    return unanswered;
  }

  Future<bool> _hasManyCardRefunds(List<ReversalPart> parts) async {
    final since = _clock.serverSyncedMs - PosInvariants.refundVelocityWindowMs;
    for (final part in parts) {
      final card = part.leg?.cardTokenHash;
      if (card == null) {
        continue;
      }
      final count = await _reversals.countCardRefundsSince(
        cardTokenHash: card,
        sinceServerMs: since,
      );
      if (count >= PosInvariants.refundVelocityMaxAttempts) {
        return true;
      }
    }
    return false;
  }
}
