import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class UnpaidCodeCanceller {
  const UnpaidCodeCanceller({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
  }) : _walRepository = walRepository,
       _paymentGateway = paymentGateway;

  final WalRepositoryPort _walRepository;
  final PaymentGatewayPort _paymentGateway;

  Future<GatewayPaymentResult> checkOrCancel(PaymentLeg leg) async {
    final answer = await _paymentGateway.queryStatus(
      idempotencyKey: leg.idempotencyKey,
      gatewayIntentId: leg.gatewayIntentId,
    );
    final isPayableCode =
        leg.tenderType == TenderType.qris || leg.tenderType == TenderType.virtualAccount;
    if (answer.state == PaymentLegState.inFlight && isPayableCode) {
      return cancel(leg.copyWith(gatewayIntentId: answer.gatewayIntentId));
    }
    final canBeReversed = PaymentLegFsm.permittedNextStates(
      leg.fsmState,
    ).contains(PaymentLegState.reversed);
    return answer.state == PaymentLegState.reversed && !canBeReversed
        ? _withState(answer, PaymentLegState.failed)
        : answer;
  }

  Future<GatewayPaymentResult> cancel(PaymentLeg leg) async {
    var codeId = leg.gatewayIntentId;
    if (codeId == null || codeId.isEmpty) {
      final known = await _check(leg, null);
      codeId = known.gatewayIntentId;
      if (known.state != PaymentLegState.unknownTimeout || codeId == null || codeId.isEmpty) {
        return known;
      }
    }
    await _walRepository.updatePaymentLeg(leg.copyWith(gatewayIntentId: codeId));
    final answer = await _paymentGateway.voidPayment(
      idempotencyKey: '${leg.idempotencyKey}-void',
      gatewayIntentId: codeId,
      reasonCode: StructuredReasonCode.customerCancellation.wireValue,
    );
    if (answer.state == PaymentLegState.reversed) {
      return _withState(answer, PaymentLegState.failed);
    }
    return _check(leg, codeId);
  }

  Future<GatewayPaymentResult> _check(PaymentLeg leg, String? codeId) async {
    final answer = await _paymentGateway.queryStatus(
      idempotencyKey: leg.idempotencyKey,
      gatewayIntentId: codeId,
    );
    if (answer.state == PaymentLegState.paid || answer.state == PaymentLegState.settled) {
      return answer;
    }
    final isClosed =
        answer.state == PaymentLegState.reversed ||
        answer.state == PaymentLegState.failed ||
        answer.state == PaymentLegState.expired;
    return _withState(
      answer,
      isClosed && answer.serverEventSeq > 0
          ? PaymentLegState.failed
          : PaymentLegState.unknownTimeout,
    );
  }

  static GatewayPaymentResult _withState(GatewayPaymentResult answer, PaymentLegState state) =>
      GatewayPaymentResult(
        state: state,
        serverEventSeq: answer.serverEventSeq,
        gatewayIntentId: answer.gatewayIntentId,
      );
}
