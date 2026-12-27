import 'package:aegistill_mpos/features/payment_execution/application/edc_card_phase.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:equatable/equatable.dart';

/// Immutable UI state for Screen 03A EDC Card EMV/NFC execution driven
/// exclusively by [EdcDriverPort].
final class EdcPaymentExecutionState extends Equatable {
  const EdcPaymentExecutionState({
    required this.amountMinor,
    this.phase = EdcCardPhase.waitingForCard,
    this.idempotencyKey = '',
    this.isVelocityLocked = false,
    this.terminalErrorMessage,
    this.approvedFrame,
  });

  final int amountMinor;
  final EdcCardPhase phase;
  final String idempotencyKey;
  final bool isVelocityLocked;
  final String? terminalErrorMessage;
  final EdcFrame? approvedFrame;

  bool get isApproved => approvedFrame != null;

  EdcPaymentExecutionState copyWith({
    int? amountMinor,
    EdcCardPhase? phase,
    String? idempotencyKey,
    bool? isVelocityLocked,
    String? terminalErrorMessage,
    bool clearTerminalErrorMessage = false,
    EdcFrame? approvedFrame,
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
  ];
}
