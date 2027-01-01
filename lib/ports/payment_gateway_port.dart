import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

class GatewayPaymentRequest {
  const GatewayPaymentRequest({
    required this.orderId,
    required this.paymentLegId,
    required this.idempotencyKey,
    required this.tenderType,
    required this.amountMinor,
    this.maskedCardHash,
    this.resellerId,
  });

  final String orderId;
  final String paymentLegId;
  final String idempotencyKey;
  final TenderType tenderType;
  final Money amountMinor;
  final String? maskedCardHash;
  final String? resellerId;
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
    this.vaNumber,
    this.vaBank,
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
  final String? vaNumber;
  final String? vaBank;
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
  final Money cardTotalMinor;
  final Money qrisWalletTotalMinor;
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
    required Money amountMinor,
    required String reasonCode,
  });
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId);
}
