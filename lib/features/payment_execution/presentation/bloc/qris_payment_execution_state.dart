import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/payment_execution/application/qris_cancel_status.dart';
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
    this.cancelStatus = QrisCancelStatus.none,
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
  final QrisCancelStatus cancelStatus;

  bool get isSettled => settlementResult != null;
  bool get isCancelling => cancelStatus == QrisCancelStatus.cancelling;
  bool get isCancelled => cancelStatus == QrisCancelStatus.cancelled;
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
    QrisCancelStatus? cancelStatus,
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
      cancelStatus: cancelStatus ?? this.cancelStatus,
    );
  }

  QrisPaymentExecutionState withPaymentCode(
    GatewayPaymentResult result, {
    required bool isVirtualAccount,
  }) {
    final isPaid = result.state == PaymentLegState.paid || result.state == PaymentLegState.settled;
    final code = (isVirtualAccount ? result.vaNumber : result.qrPayload)?.trim();
    final hasCode = code != null && code.isNotEmpty;
    if (isPaid || !hasCode) {
      return copyWith(
        isAuthorizing: false,
        gatewayIntentId: result.gatewayIntentId,
        canCheckStatus: false,
        settlementResult: isPaid ? result : null,
        errorMessage: isPaid
            ? null
            : Notice(isVirtualAccount ? NoticeCode.vaUnavailable : NoticeCode.qrUnavailable),
      );
    }
    return copyWith(
      isAuthorizing: false,
      gatewayIntentId: result.gatewayIntentId,
      qrPayload: isVirtualAccount ? null : code,
      vaNumber: isVirtualAccount ? code : null,
      vaBank: isVirtualAccount ? result.vaBank?.trim() : null,
      remainingTtlMs: QrisExpiryGuard.qrTtlMs,
      canCheckStatus: true,
      clearErrorMessage: true,
    );
  }

  QrisPaymentExecutionState withCancelResult(GatewayPaymentResult result) {
    final isPaid = result.state == PaymentLegState.paid || result.state == PaymentLegState.settled;
    return copyWith(
      isAuthorizing: false,
      isPolling: false,
      settlementResult: isPaid ? result : null,
      cancelStatus: isPaid
          ? QrisCancelStatus.none
          : result.state == PaymentLegState.failed
          ? QrisCancelStatus.cancelled
          : QrisCancelStatus.unconfirmed,
      clearErrorMessage: true,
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
    cancelStatus,
  ];
}
