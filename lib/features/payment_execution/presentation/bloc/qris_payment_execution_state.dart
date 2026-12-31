import 'package:equatable/equatable.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/application/saved_payment.dart';
import 'package:pos/ports/payment_gateway_port.dart';

final class QrisPaymentExecutionState extends Equatable {
  const QrisPaymentExecutionState({
    required this.amountMinor,
    this.idempotencyKey = '',
    this.gatewayIntentId,
    this.qrPayload,
    this.vaNumber,
    this.vaBank,
    this.remainingTtlMs = QrisExpiryGuard.qrTtlMs,
    this.isAuthorizing = false,
    this.isPolling = false,
    this.canCheckStatus = true,
    this.errorMessage,
    this.settlementResult,
    this.savedPayment,
  });

  final int amountMinor;
  final String idempotencyKey;
  final String? gatewayIntentId;
  final String? qrPayload;
  final String? vaNumber;
  final String? vaBank;
  final int remainingTtlMs;
  final bool isAuthorizing;
  final bool isPolling;
  final bool canCheckStatus;
  final Notice? errorMessage;
  final GatewayPaymentResult? settlementResult;
  final SavedPayment? savedPayment;

  bool get isSettled => settlementResult != null;
  bool get isExpired => remainingTtlMs <= 0;

  QrisPaymentExecutionState copyWith({
    int? amountMinor,
    String? idempotencyKey,
    String? gatewayIntentId,
    bool clearGatewayIntentId = false,
    String? qrPayload,
    bool clearQrPayload = false,
    String? vaNumber,
    bool clearVaNumber = false,
    String? vaBank,
    bool clearVaBank = false,
    int? remainingTtlMs,
    bool? isAuthorizing,
    bool? isPolling,
    bool? canCheckStatus,
    Notice? errorMessage,
    bool clearErrorMessage = false,
    GatewayPaymentResult? settlementResult,
    SavedPayment? savedPayment,
  }) {
    return QrisPaymentExecutionState(
      amountMinor: amountMinor ?? this.amountMinor,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      gatewayIntentId: clearGatewayIntentId ? null : (gatewayIntentId ?? this.gatewayIntentId),
      qrPayload: clearQrPayload ? null : (qrPayload ?? this.qrPayload),
      vaNumber: clearVaNumber ? null : (vaNumber ?? this.vaNumber),
      vaBank: clearVaBank ? null : (vaBank ?? this.vaBank),
      remainingTtlMs: remainingTtlMs ?? this.remainingTtlMs,
      isAuthorizing: isAuthorizing ?? this.isAuthorizing,
      isPolling: isPolling ?? this.isPolling,
      canCheckStatus: canCheckStatus ?? this.canCheckStatus,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      settlementResult: settlementResult ?? this.settlementResult,
      savedPayment: savedPayment ?? this.savedPayment,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    amountMinor,
    idempotencyKey,
    gatewayIntentId,
    qrPayload,
    vaNumber,
    vaBank,
    remainingTtlMs,
    isAuthorizing,
    isPolling,
    canCheckStatus,
    errorMessage,
    settlementResult,
    savedPayment,
  ];
}
