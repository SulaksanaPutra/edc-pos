import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/fsm/payment_leg_fsm.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/payment_gateway_port.dart';

/// Executes individual payment legs against Cash, EDC, or Payment Gateway ports
/// while enforcing monotonic `PaymentLegFsm` transitions (`#45`).
final class CheckoutSagaLegExecutor {
  const CheckoutSagaLegExecutor({
    required PaymentGatewayPort paymentGateway,
    required EdcDriverPort edcDriver,
    required DualClock dualClock,
  }) : _paymentGateway = paymentGateway,
       _edcDriver = edcDriver,
       _dualClock = dualClock;

  static const int holdLeaseTtlMs = 180000;

  final PaymentGatewayPort _paymentGateway;
  final EdcDriverPort _edcDriver;
  final DualClock _dualClock;

  Future<PaymentLeg> reserveHold({required Order order, required PaymentLeg leg}) async {
    final holdResult = await _paymentGateway.hold(
      GatewayPaymentRequest(
        orderId: order.id,
        paymentLegId: leg.id,
        idempotencyKey: leg.idempotencyKey,
        tenderType: leg.tenderType,
        amountMinor: leg.amountMinor,
      ),
    );
    final nextSeq = holdResult.serverEventSeq > leg.serverEventSeq
        ? holdResult.serverEventSeq
        : leg.serverEventSeq + 1;
    return PaymentLegFsm.applyTransition(
      leg: leg,
      next: holdResult.state,
      incomingSeq: nextSeq,
      updatedAtServerMs: _dualClock.serverSyncedMs,
    ).copyWith(
      gatewayIntentId: holdResult.gatewayIntentId ?? leg.gatewayIntentId,
      expiresAtMonotonicMs: _dualClock.monotonicMs + holdLeaseTtlMs,
    );
  }

  Future<PaymentLeg> commitHold({required PaymentLeg leg}) async {
    final commitResult = await _paymentGateway.commitHold(
      gatewayIntentId: leg.gatewayIntentId ?? leg.idempotencyKey,
      idempotencyKey: '${leg.idempotencyKey}-commit',
    );
    final nextSeq = commitResult.serverEventSeq > leg.serverEventSeq
        ? commitResult.serverEventSeq
        : leg.serverEventSeq + 1;
    return PaymentLegFsm.applyTransition(
      leg: leg,
      next: commitResult.state,
      incomingSeq: nextSeq,
      updatedAtServerMs: _dualClock.serverSyncedMs,
    ).copyWith(approvalCode: commitResult.approvalCode ?? leg.approvalCode);
  }

  Future<PaymentLeg> captureLeg({required Order order, required PaymentLeg leg}) async {
    if (leg.tenderType == TenderType.cash) {
      return PaymentLegFsm.applyTransition(
        leg: leg,
        next: PaymentLegState.paid,
        incomingSeq: leg.serverEventSeq + 1,
        updatedAtServerMs: _dualClock.serverSyncedMs,
      );
    }
    if (leg.tenderType == TenderType.edcCard) {
      EdcFrame? lastFrame;
      await for (final frame in _edcDriver.startSale(
        idempotencyKey: leg.idempotencyKey,
        amountMinor: leg.amountMinor,
      )) {
        lastFrame = frame;
      }
      final approved = lastFrame?.phase == EdcTerminalPhase.approved;
      return PaymentLegFsm.applyTransition(
        leg: leg,
        next: approved ? PaymentLegState.paid : PaymentLegState.failed,
        incomingSeq: leg.serverEventSeq + 1,
        updatedAtServerMs: _dualClock.serverSyncedMs,
      ).copyWith(
        approvalCode: lastFrame?.approvalCode ?? leg.approvalCode,
        maskedPan: lastFrame?.maskedPan ?? leg.maskedPan,
        cardTokenHash: lastFrame?.cardTokenHash ?? leg.cardTokenHash,
      );
    }
    final result = await _paymentGateway.authorize(
      GatewayPaymentRequest(
        orderId: order.id,
        paymentLegId: leg.id,
        idempotencyKey: leg.idempotencyKey,
        tenderType: leg.tenderType,
        amountMinor: leg.amountMinor,
      ),
    );
    final nextSeq = result.serverEventSeq > leg.serverEventSeq
        ? result.serverEventSeq
        : leg.serverEventSeq + 1;
    return PaymentLegFsm.applyTransition(
      leg: leg,
      next: result.state,
      incomingSeq: nextSeq,
      updatedAtServerMs: _dualClock.serverSyncedMs,
    ).copyWith(
      gatewayIntentId: result.gatewayIntentId ?? leg.gatewayIntentId,
      approvalCode: result.approvalCode ?? leg.approvalCode,
    );
  }
}
