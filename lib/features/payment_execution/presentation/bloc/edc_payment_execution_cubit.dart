import 'dart:async';

import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/utils/pan_masker.dart';
import 'package:aegistill_mpos/features/payment_execution/application/edc_card_phase.dart';
import 'package:aegistill_mpos/features/payment_execution/application/edc_card_velocity_guard.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/edc_payment_execution_state.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

/// Drives Screen 03A EDC Card execution strictly from [EdcDriverPort.startSale]
/// telemetry frames, with zero local approval fallbacks.
class EdcPaymentExecutionCubit extends Cubit<EdcPaymentExecutionState> {
  EdcPaymentExecutionCubit({
    required EdcDriverPort edcDriver,
    required DualClock clock,
    required int amountMinor,
    EdcCardVelocityGuard? velocityGuard,
    Uuid? uuid,
  }) : _edcDriver = edcDriver,
       _clock = clock,
       _velocityGuard = velocityGuard ?? EdcCardVelocityGuard(),
       _uuid = uuid ?? const Uuid(),
       super(EdcPaymentExecutionState(amountMinor: amountMinor));

  final EdcDriverPort _edcDriver;
  final DualClock _clock;
  final EdcCardVelocityGuard _velocityGuard;
  final Uuid _uuid;

  StreamSubscription<EdcFrame>? _saleSubscription;

  /// Starts or retries an EMV/NFC sale against [EdcDriverPort].
  Future<void> startSale({String? reuseIdempotencyKey}) async {
    if (isClosed || state.isApproved) {
      return;
    }

    final nowMs = _clock.monotonicMs;
    if (!_velocityGuard.tryRecordAttempt(nowMs)) {
      emit(state.copyWith(isVelocityLocked: true));
      return;
    }

    await _saleSubscription?.cancel();
    _saleSubscription = null;
    if (isClosed) {
      return;
    }

    final key = (reuseIdempotencyKey != null && reuseIdempotencyKey.trim().isNotEmpty)
        ? reuseIdempotencyKey.trim()
        : _uuid.v7();

    emit(
      state.copyWith(
        phase: EdcCardPhase.waitingForCard,
        idempotencyKey: key,
        isVelocityLocked: false,
        clearTerminalErrorMessage: true,
      ),
    );

    _saleSubscription = _edcDriver
        .startSale(idempotencyKey: key, amountMinor: state.amountMinor)
        .listen(
          _onFrame,
          onError: (Object error) {
            if (isClosed) {
              return;
            }
            emit(
              state.copyWith(
                phase: EdcCardPhase.waitingForCard,
                terminalErrorMessage: PanMasker.sanitize(error.toString()),
              ),
            );
          },
        );
  }

  void _onFrame(EdcFrame frame) {
    if (isClosed) {
      return;
    }
    switch (frame.phase) {
      case EdcTerminalPhase.idle:
      case EdcTerminalPhase.waitingForCard:
        emit(state.copyWith(phase: EdcCardPhase.waitingForCard, clearTerminalErrorMessage: true));
      case EdcTerminalPhase.readingChip:
        emit(state.copyWith(phase: EdcCardPhase.readingChip, clearTerminalErrorMessage: true));
      case EdcTerminalPhase.authorizing:
        emit(state.copyWith(phase: EdcCardPhase.authorizing, clearTerminalErrorMessage: true));
      case EdcTerminalPhase.earlyChipPull:
        emit(state.copyWith(phase: EdcCardPhase.cardRemovedEarly, clearTerminalErrorMessage: true));
      case EdcTerminalPhase.nfcClash:
        emit(
          state.copyWith(phase: EdcCardPhase.multiCardCollision, clearTerminalErrorMessage: true),
        );
      case EdcTerminalPhase.declined:
      case EdcTerminalPhase.disconnected:
        emit(
          state.copyWith(
            phase: EdcCardPhase.waitingForCard,
            terminalErrorMessage: frame.sanitizedMessage,
          ),
        );
      case EdcTerminalPhase.approved:
        emit(state.copyWith(approvedFrame: frame, clearTerminalErrorMessage: true));
    }
  }

  /// Requests hardware-level abort of any active sale before leaving Screen 03A.
  Future<void> cancelActiveSale() async {
    await _saleSubscription?.cancel();
    _saleSubscription = null;
    try {
      await _edcDriver.cancelActiveSale();
    } on Object catch (error) {
      if (isClosed) {
        return;
      }
      emit(state.copyWith(terminalErrorMessage: PanMasker.sanitize(error.toString())));
    }
  }

  @override
  Future<void> close() async {
    await _saleSubscription?.cancel();
    _saleSubscription = null;
    return super.close();
  }
}
