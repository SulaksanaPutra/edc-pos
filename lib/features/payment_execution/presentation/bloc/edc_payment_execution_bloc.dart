import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/pan_masker.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/edc_card_phase.dart';
import 'package:pos/features/payment_execution/application/edc_card_velocity_guard.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_state.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:uuid/uuid.dart';

export 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_event.dart';
export 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_state.dart';

class EdcPaymentExecutionBloc extends Bloc<EdcPaymentExecutionEvent, EdcPaymentExecutionState> {
  EdcPaymentExecutionBloc({
    required EdcDriverPort edcDriver,
    required DualClock clock,
    required Money amountMinor,
    EdcCardVelocityGuard? velocityGuard,
    Uuid? uuid,
  }) : _edcDriver = edcDriver,
       _clock = clock,
       _amount = amountMinor,
       _velocityGuard = velocityGuard ?? EdcCardVelocityGuard(),
       _uuid = uuid ?? const Uuid(),
       super(EdcPaymentExecutionState(amountMinor: amountMinor.minor)) {
    on<EdcPaymentExecutionSaleStarted>(_onSaleStarted);
    on<EdcPaymentExecutionSaleCancelled>(_onSaleCancelled);
    on<EdcPaymentExecutionFrameReceived>(_onFrameReceived);
    on<EdcPaymentExecutionStreamErrorReceived>(_onStreamErrorReceived);
  }

  final EdcDriverPort _edcDriver;
  final DualClock _clock;
  final Money _amount;
  final EdcCardVelocityGuard _velocityGuard;
  final Uuid _uuid;

  StreamSubscription<EdcFrame>? _saleSubscription;

  Future<void> _onSaleStarted(
    EdcPaymentExecutionSaleStarted event,
    Emitter<EdcPaymentExecutionState> emit,
  ) async {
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

    final reuseKey = event.reuseIdempotencyKey;
    final key = (reuseKey != null && reuseKey.trim().isNotEmpty) ? reuseKey.trim() : _uuid.v7();

    emit(
      state.copyWith(
        phase: EdcCardPhase.waitingForCard,
        idempotencyKey: key,
        isVelocityLocked: false,
        clearTerminalErrorMessage: true,
      ),
    );

    _saleSubscription = _edcDriver
        .startSale(idempotencyKey: key, amountMinor: _amount)
        .listen(
          (frame) {
            if (!isClosed) {
              add(EdcPaymentExecutionFrameReceived(frame: frame));
            }
          },
          onError: (Object error) {
            if (!isClosed) {
              add(
                EdcPaymentExecutionStreamErrorReceived(
                  errorMessage: PanMasker.sanitize(error.toString()),
                ),
              );
            }
          },
        );
  }

  void _onFrameReceived(
    EdcPaymentExecutionFrameReceived event,
    Emitter<EdcPaymentExecutionState> emit,
  ) {
    if (isClosed) {
      return;
    }
    final frame = event.frame;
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

  void _onStreamErrorReceived(
    EdcPaymentExecutionStreamErrorReceived event,
    Emitter<EdcPaymentExecutionState> emit,
  ) {
    if (isClosed) {
      return;
    }
    emit(
      state.copyWith(phase: EdcCardPhase.waitingForCard, terminalErrorMessage: event.errorMessage),
    );
  }

  Future<void> _onSaleCancelled(
    EdcPaymentExecutionSaleCancelled event,
    Emitter<EdcPaymentExecutionState> emit,
  ) async {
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
