import 'package:equatable/equatable.dart';
import 'package:pos/features/payment_execution/application/edc_cancel_status.dart';
import 'package:pos/features/payment_execution/application/edc_card_phase.dart';
import 'package:pos/features/payment_execution/application/saved_payment.dart';
import 'package:pos/ports/edc_driver_port.dart';

final class EdcPaymentExecutionState extends Equatable {
  const EdcPaymentExecutionState({
    required this.amountMinor,
    this.phase = EdcCardPhase.waitingForCard,
    this.idempotencyKey = '',
    this.isVelocityLocked = false,
    this.terminalErrorMessage,
    this.approvedFrame,
    this.cancelStatus = EdcCancelStatus.none,
    this.savedPayment,
    this.isSaveFailed = false,
  });

  final int amountMinor;
  final EdcCardPhase phase;
  final String idempotencyKey;
  final bool isVelocityLocked;
  final String? terminalErrorMessage;
  final EdcFrame? approvedFrame;
  final EdcCancelStatus cancelStatus;
  final SavedPayment? savedPayment;
  final bool isSaveFailed;

  bool get isApproved => approvedFrame != null;

  bool get isCancelPending =>
      cancelStatus == EdcCancelStatus.cancelling || cancelStatus == EdcCancelStatus.unconfirmed;

  EdcPaymentExecutionState copyWith({
    int? amountMinor,
    EdcCardPhase? phase,
    String? idempotencyKey,
    bool? isVelocityLocked,
    String? terminalErrorMessage,
    bool clearTerminalErrorMessage = false,
    EdcFrame? approvedFrame,
    EdcCancelStatus? cancelStatus,
    SavedPayment? savedPayment,
    bool? isSaveFailed,
  }) {
    return EdcPaymentExecutionState(
      amountMinor: amountMinor ?? this.amountMinor,
      phase: phase ?? this.phase,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      isVelocityLocked: isVelocityLocked ?? this.isVelocityLocked,
      terminalErrorMessage: clearTerminalErrorMessage
          ? null
          : (terminalErrorMessage ?? this.terminalErrorMessage),
      approvedFrame: approvedFrame ?? this.approvedFrame,
      cancelStatus: cancelStatus ?? this.cancelStatus,
      savedPayment: savedPayment ?? this.savedPayment,
      isSaveFailed: isSaveFailed ?? this.isSaveFailed,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    amountMinor,
    phase,
    idempotencyKey,
    isVelocityLocked,
    terminalErrorMessage,
    approvedFrame,
    cancelStatus,
    savedPayment,
    isSaveFailed,
  ];
}
