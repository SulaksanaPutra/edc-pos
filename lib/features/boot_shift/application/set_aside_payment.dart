import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';

PaymentLeg setAsidePayment(PaymentLeg leg, {required int updatedAtServerMs}) {
  PaymentLeg advance(PaymentLeg current, PaymentLegState next) => PaymentLegFsm.applyTransition(
    leg: current,
    next: next,
    incomingSeq: current.serverEventSeq + 1,
    updatedAtServerMs: updatedAtServerMs,
  );
  return switch (leg.fsmState) {
    PaymentLegState.held => advance(
      advance(leg, PaymentLegState.compensating),
      PaymentLegState.failed,
    ),
    PaymentLegState.compensating => advance(leg, PaymentLegState.failed),
    PaymentLegState.initiated ||
    PaymentLegState.inFlight ||
    PaymentLegState.unknownTimeout ||
    PaymentLegState.paid ||
    PaymentLegState.settled ||
    PaymentLegState.reversed ||
    PaymentLegState.failed ||
    PaymentLegState.expired => advance(leg, PaymentLegState.expired),
  };
}
