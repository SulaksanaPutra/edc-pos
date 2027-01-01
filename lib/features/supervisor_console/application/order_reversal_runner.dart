import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_void.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/reversal_approval.dart';
import 'package:pos/features/supervisor_console/application/reversal_outcome.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';
import 'package:pos/features/supervisor_console/application/reversal_plan.dart';
import 'package:pos/features/supervisor_console/application/reversal_problem.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:uuid/uuid.dart';

typedef CardReferenceRequest = Future<String?> Function(ReversalPart part);

final class OrderReversalRunner {
  const OrderReversalRunner({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
    required DualClock clock,
    this.onError,
  }) : _walRepository = walRepository,
       _paymentGateway = paymentGateway,
       _clock = clock;

  final WalRepositoryPort _walRepository;
  final PaymentGatewayPort _paymentGateway;
  final DualClock _clock;
  final void Function(Object error, StackTrace stackTrace)? onError;

  static const Uuid _uuid = Uuid();

  Future<ReversalOutcome> executeVoid(
    ReversalPlan plan,
    ReversalApproval approval, {
    required CardReferenceRequest askCardReference,
  }) async {
    final order = plan.order;
    final references = <String, String>{};
    final returned = <ReversalPart>[];
    final electronic = <ReversalPart>[
      ...plan.returnable.where((part) => part.isBank),
      ...plan.returnable.where((part) => part.isCard),
    ];
    final request = electronic.isEmpty
        ? null
        : ExceptionEvent(
            id: 'void-${order.id}',
            type: ExceptionType.pendingAutoReversal,
            orderId: order.id,
            gatewayRef: order.receiptNumber,
            amountMinor: electronic.fold(
              Money.zero(order.totalMinor.currency),
              (sum, part) => sum + part.amount,
            ),
            status: ExceptionStatus.open,
            createdAtServerMs: _clock.serverSyncedMs,
          );
    try {
      if (request != null) {
        await _walRepository.commitReversalRequest(
          request: request,
          expectedVersion: order.version,
        );
      }
      for (final part in electronic) {
        final leg = part.leg;
        if (leg == null) {
          continue;
        }
        final ReversalProblem? problem;
        if (part.isBank) {
          problem = await _voidAtBank(leg, approval);
          references[leg.id] = leg.gatewayIntentId ?? '';
        } else {
          final reference = await askCardReference(part);
          problem = reference == null ? ReversalProblem.cardNotConfirmed : null;
          references[leg.id] = reference ?? '';
        }
        if (problem != null) {
          final hasReturnedNothing = returned.isEmpty && problem != ReversalProblem.bankUnconfirmed;
          if (hasReturnedNothing && request != null) {
            await _closeRequest(request, approval.supervisorId, ExceptionStatus.resolved);
          }
          return ReversalOutcome(returned: returned, problem: problem);
        }
        returned.add(part);
      }
      final cashBefore = await _cashInDrawer(order);
      await _walRepository.applyVoidWithOcc(
        orderVoid: OrderVoid(
          id: _uuid.v7(),
          orderId: order.id,
          idempotencyKey: 'void-${order.id}',
          reasonCode: approval.reasonCode,
          authorizedBySupervisorId: approval.supervisorId,
          gatewayRefsByLegId: references,
          createdAtServerMs: _clock.serverSyncedMs,
        ),
        expectedVersion: order.version,
      );
      if (request != null) {
        await _closeRequest(request, approval.supervisorId, ExceptionStatus.refunded);
      }
      final cash = cashBefore - await _cashInDrawer(order);
      return ReversalOutcome(
        returned: <ReversalPart>[
          for (final part in plan.returnable)
            part.isCash ? ReversalPart(leg: part.leg, amount: cash) : part,
        ],
      );
    } on Object catch (error, stackTrace) {
      onError?.call(error, stackTrace);
      return ReversalOutcome(returned: returned, problem: ReversalProblem.notSaved);
    }
  }

  Future<ReversalOutcome> executeRefund(
    ReversalPlan plan,
    ReversalApproval approval, {
    required Money amount,
    required CardReferenceRequest askCardReference,
  }) async {
    if (!amount.isPositive || amount > plan.maxAmount) {
      return const ReversalOutcome(problem: ReversalProblem.notAllowed);
    }
    final order = plan.order;
    final returned = <ReversalPart>[];
    try {
      for (final part in _partsToRefund(plan, amount)) {
        final version = order.version + returned.length;
        final leg = part.leg;
        if (leg != null && part.isBank) {
          final problem = await _refundAtBank(plan, part, leg, approval, version);
          if (problem != null) {
            return ReversalOutcome(returned: returned, problem: problem);
          }
          returned.add(part);
          continue;
        }
        final reference = part.isCard ? await askCardReference(part) : null;
        if (part.isCard && reference == null) {
          return ReversalOutcome(returned: returned, problem: ReversalProblem.cardNotConfirmed);
        }
        final cashBefore = await _cashInDrawer(order);
        await _saveRefund(
          order,
          part,
          approval,
          version: version,
          id: 'refund-${order.id}-$version',
          reference: reference,
        );
        returned.add(
          part.isCash
              ? ReversalPart(leg: part.leg, amount: cashBefore - await _cashInDrawer(order))
              : part,
        );
      }
    } on Object catch (error, stackTrace) {
      onError?.call(error, stackTrace);
      return ReversalOutcome(returned: returned, problem: ReversalProblem.notSaved);
    }
    return ReversalOutcome(returned: returned);
  }

  Future<Money> _cashInDrawer(Order order) async {
    final entries = await _walRepository.getLedgerEntriesForOrder(order.id);
    return entries
        .where((entry) => entry.accountCode == AccountCode.cash)
        .fold<Money>(
          Money.zero(order.totalMinor.currency),
          (sum, entry) => sum + entry.debitMinor - entry.creditMinor,
        );
  }

  List<ReversalPart> _partsToRefund(ReversalPlan plan, Money amount) {
    final unanswered = plan.unansweredRefund;
    if (unanswered == null) {
      return plan.partsFor(amount);
    }
    return <ReversalPart>[
      for (final part in plan.returnable)
        if (part.leg?.id == unanswered.paymentLegId)
          ReversalPart(leg: part.leg, amount: unanswered.amountMinor),
    ];
  }

  Future<ReversalProblem?> _voidAtBank(PaymentLeg leg, ReversalApproval approval) async {
    final paymentId = leg.gatewayIntentId;
    if (paymentId == null || paymentId.isEmpty) {
      return ReversalProblem.bankRefused;
    }
    final answer = await _paymentGateway.voidPayment(
      idempotencyKey: '${leg.idempotencyKey}-reversal',
      gatewayIntentId: paymentId,
      reasonCode: approval.reasonCode.wireValue,
    );
    if (answer.state == PaymentLegState.reversed) {
      return null;
    }
    final known = await _paymentGateway.queryStatus(
      idempotencyKey: leg.idempotencyKey,
      gatewayIntentId: paymentId,
    );
    if (known.state == PaymentLegState.reversed) {
      return null;
    }
    final isUnknown =
        known.state == PaymentLegState.unknownTimeout ||
        answer.state == PaymentLegState.unknownTimeout;
    return isUnknown ? ReversalProblem.bankUnconfirmed : ReversalProblem.bankRefused;
  }

  Future<ReversalProblem?> _refundAtBank(
    ReversalPlan plan,
    ReversalPart part,
    PaymentLeg leg,
    ReversalApproval approval,
    int version,
  ) async {
    final paymentId = leg.gatewayIntentId;
    if (paymentId == null || paymentId.isEmpty) {
      return ReversalProblem.bankRefused;
    }
    final request =
        plan.unansweredRefund ??
        ExceptionEvent(
          id: _uuid.v7(),
          type: ExceptionType.pendingAutoReversal,
          orderId: plan.order.id,
          paymentLegId: leg.id,
          gatewayRef: paymentId,
          amountMinor: part.amount,
          status: ExceptionStatus.open,
          createdAtServerMs: _clock.serverSyncedMs,
        );
    await _walRepository.commitReversalRequest(request: request, expectedVersion: version);
    final answer = await _paymentGateway.refundPayment(
      idempotencyKey: request.id,
      gatewayIntentId: paymentId,
      amountMinor: request.amountMinor,
      reasonCode: approval.reasonCode.wireValue,
    );
    final isReturned =
        answer.errorCode == null &&
        (answer.state == PaymentLegState.reversed ||
            answer.state == PaymentLegState.paid ||
            answer.state == PaymentLegState.settled);
    if (isReturned) {
      await _saveRefund(
        plan.order,
        part,
        approval,
        version: version,
        id: request.id,
        reference: paymentId,
      );
      await _closeRequest(request, approval.supervisorId, ExceptionStatus.refunded);
      return null;
    }
    final isUnanswered = answer.state == PaymentLegState.unknownTimeout || answer.errorCode == null;
    if (isUnanswered) {
      return ReversalProblem.bankUnconfirmed;
    }
    await _closeRequest(request, approval.supervisorId, ExceptionStatus.resolved);
    return ReversalProblem.bankRefused;
  }

  Future<void> _closeRequest(ExceptionEvent request, String supervisorId, ExceptionStatus status) =>
      _walRepository.saveExceptionEvent(
        request.copyWith(
          status: status,
          resolvedBySupervisorId: supervisorId,
          resolvedAtServerMs: _clock.serverSyncedMs,
        ),
      );

  Future<void> _saveRefund(
    Order order,
    ReversalPart part,
    ReversalApproval approval, {
    required int version,
    required String id,
    required String? reference,
  }) => _walRepository.applyRefundWithOcc(
    refund: RefundRecord(
      id: id,
      orderId: order.id,
      paymentLegId: part.leg?.id,
      idempotencyKey: id,
      amountMinor: part.amount,
      reasonCode: approval.reasonCode,
      authorizedBySupervisorId: approval.supervisorId,
      gatewayRefundRef: reference,
      createdAtServerMs: _clock.serverSyncedMs,
    ),
    expectedVersion: version,
  );
}
