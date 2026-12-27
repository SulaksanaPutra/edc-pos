import 'package:aegistill_mpos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:aegistill_mpos/ports/payment_gateway_port.dart';
import 'package:equatable/equatable.dart';

/// Immutable UI state for Screen 03B dynamic QRIS / E-Wallet execution driven
/// exclusively by [PaymentGatewayPort].
final class QrisPaymentExecutionState extends Equatable {
  const QrisPaymentExecutionState({
    required this.amountMinor,
    this.idempotencyKey = '',
    this.gatewayIntentId,
    this.qrPayload,
    this.remainingTtlMs = QrisExpiryGuard.qrTtlMs,
    this.isAuthorizing = false,
    this.isPolling = false,
    this.canCheckStatus = true,
    this.errorMessage,
    this.settlementResult,
  });

  final int amountMinor;
  final String idempotencyKey;
  final String? gatewayIntentId;
  final String? qrPayload;
  final int remainingTtlMs;
  final bool isAuthorizing;
  final bool isPolling;
  final bool canCheckStatus;
  final String? errorMessage;
  final GatewayPaymentResult? settlementResult;

  bool get isSettled => settlementResult != null;
  bool get isExpired => remainingTtlMs <= 0;

  QrisPaymentExecutionState copyWith({
    int? amountMinor,
    String? idempotencyKey,
    String? gatewayIntentId,
    bool clearGatewayIntentId = false,
    String? qrPayload,
    bool clearQrPayload = false,
    int? remainingTtlMs,
    bool? isAuthorizing,
    bool? isPolling,
    bool? canCheckStatus,
    String? errorMessage,
    bool clearErrorMessage = false,
    GatewayPaymentResult? settlementResult,
  }) {
    return QrisPaymentExecutionState(
      amountMinor: amountMinor ?? this.amountMinor,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      gatewayIntentId: clearGatewayIntentId ? null : (gatewayIntentId ?? this.gatewayIntentId),
      qrPayload: clearQrPayload ? null : (qrPayload ?? this.qrPayload),
      remainingTtlMs: remainingTtlMs ?? this.remainingTtlMs,
      isAuthorizing: isAuthorizing ?? this.isAuthorizing,
      isPolling: isPolling ?? this.isPolling,
      canCheckStatus: canCheckStatus ?? this.canCheckStatus,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      settlementResult: settlementResult ?? this.settlementResult,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    amountMinor,
    idempotencyKey,
    gatewayIntentId,
    qrPayload,
    remainingTtlMs,
    isAuthorizing,
    isPolling,
    canCheckStatus,
    errorMessage,
    settlementResult,
  ];
}
