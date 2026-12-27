import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';

class GatewayPaymentRequest {
  const GatewayPaymentRequest({
    required this.orderId,
    required this.paymentLegId,
    required this.idempotencyKey,
    required this.tenderType,
    required this.amountMinor,
    this.maskedCardHash,
  });

  final String orderId;
  final String paymentLegId;
  final String idempotencyKey;
  final TenderType tenderType;
  final int amountMinor;
  final String? maskedCardHash;
}

class GatewayPaymentResult {
  const GatewayPaymentResult({
    required this.state,
    required this.serverEventSeq,
    this.gatewayIntentId,
    this.approvalCode,
    this.rrn,
    this.maskedPan,
    this.qrPayload,
    this.errorCode,
    this.errorMessage,
  });

  final PaymentLegState state;
  final int serverEventSeq;
  final String? gatewayIntentId;
  final String? approvalCode;
  final String? rrn;
  final String? maskedPan;
  final String? qrPayload;
  final String? errorCode;
  final String? errorMessage;
}

class AcquirerClearingSummary {
  const AcquirerClearingSummary({
    required this.batchId,
    required this.cardTotalMinor,
    required this.qrisWalletTotalMinor,
  });

  final String batchId;
  final int cardTotalMinor;
  final int qrisWalletTotalMinor;
}

abstract interface class PaymentGatewayPort {
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request);
  Future<GatewayPaymentResult> hold(GatewayPaymentRequest request);
  Future<GatewayPaymentResult> commitHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  });
  Future<GatewayPaymentResult> releaseHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  });
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  });
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  });
  Future<GatewayPaymentResult> refundPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required int amountMinor,
    required String reasonCode,
  });
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId);
}
