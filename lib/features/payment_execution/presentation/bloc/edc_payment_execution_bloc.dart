import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/pan_masker.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/edc_cancel_status.dart';
import 'package:pos/features/payment_execution/application/edc_card_phase.dart';
import 'package:pos/features/payment_execution/application/edc_card_velocity_guard.dart';
import 'package:pos/features/payment_execution/application/edc_sale_end.dart';
import 'package:pos/features/payment_execution/application/saved_payment.dart';
import 'package:pos/features/payment_execution/application/unpaid_leg_tracker.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_state.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:uuid/uuid.dart';

export 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_event.dart';
export 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_state.dart';

class EdcPaymentExecutionBloc extends Bloc<EdcPaymentExecutionEvent, EdcPaymentExecutionState> {
  EdcPaymentExecutionBloc({
    required EdcDriverPort edcDriver,
    required WalRepositoryPort walRepository,
    required SavedPaymentBuilder buildPayment,
    required DualClock clock,
    required Money amountMinor,
    EdcCardVelocityGuard? velocityGuard,
    Uuid? uuid,
    this.cancelTimeout = const Duration(seconds: 10),
  }) : _edcDriver = edcDriver,
       _walRepository = walRepository,
       _buildPayment = buildPayment,
       _unpaidLeg = UnpaidLegTracker(walRepository: walRepository, clock: clock),
       _clock = clock,
       _amount = amountMinor,
       _velocityGuard = velocityGuard ?? EdcCardVelocityGuard(),
       _uuid = uuid ?? const Uuid(),
       super(EdcPaymentExecutionState(amountMinor: amountMinor.minor)) {
    _unpaidLeg.onError = addError;
    on<EdcPaymentExecutionSaleStarted>(_onSaleStarted);
    on<EdcPaymentExecutionSaleCancelled>(_onSaleCancelled);
    on<EdcPaymentExecutionFrameReceived>(_onFrameReceived);
    on<EdcPaymentExecutionStreamErrorReceived>(_onStreamErrorReceived);
    on<EdcPaymentExecutionStreamEnded>(_onStreamEnded);
    on<EdcPaymentExecutionCancelTimedOut>(_onCancelTimedOut);
  }

  final EdcDriverPort _edcDriver;
  final WalRepositoryPort _walRepository;
  final SavedPaymentBuilder _buildPayment;
  final DualClock _clock;
  final Money _amount;
  final EdcCardVelocityGuard _velocityGuard;
  final UnpaidLegTracker _unpaidLeg;
  final Uuid _uuid;
  final Duration cancelTimeout;

  StreamSubscription<EdcFrame>? _saleSubscription;
  Timer? _cancelTimer;
  bool _isSaleOpen = false;
  bool _isStarting = false;
  bool _hasTerminalStarted = false;
  bool _isListening = false;
  bool _isClosing = false;

  bool get _isSaleRunning =>
      _isStarting ||
      (_isSaleOpen &&
          state.terminalErrorMessage == null &&
          state.phase != EdcCardPhase.cardRemovedEarly &&
          state.phase != EdcCardPhase.multiCardCollision);

  Future<void> _onSaleStarted(
    EdcPaymentExecutionSaleStarted event,
    Emitter<EdcPaymentExecutionState> emit,
  ) async {
    if (_isSaleRunning) return;
    _isStarting = true;
    try {
      await _startSale(event, emit);
    } finally {
      _isStarting = false;
    }
  }

  Future<void> _startSale(
    EdcPaymentExecutionSaleStarted event,
    Emitter<EdcPaymentExecutionState> emit,
  ) async {
    if (isClosed || state.isApproved || state.isCancelPending) {
      return;
    }

    final nowMs = _clock.monotonicMs;
    if (!_velocityGuard.tryRecordAttempt(nowMs)) {
      emit(state.copyWith(isVelocityLocked: true));
      return;
    }

    await _saleSubscription?.cancel();
    _saleSubscription = null;
    if (isClosed) return;

    final reuseKey = event.reuseIdempotencyKey;
    final key = (reuseKey != null && reuseKey.trim().isNotEmpty) ? reuseKey.trim() : _uuid.v7();

    emit(
      state.copyWith(
        phase: EdcCardPhase.waitingForCard,
        idempotencyKey: key,
        isVelocityLocked: false,
        clearTerminalErrorMessage: true,
        isSaveFailed: false,
      ),
    );

    if (_unpaidLeg.leg?.idempotencyKey != key) {
      try {
        final payment = await _buildPayment(key);
        await _walRepository.commitOrderAndLegs(
          order: payment.order,
          lineItems: payment.lineItems,
          legs: <PaymentLeg>[payment.leg],
        );
        _unpaidLeg.leg = payment.leg;
        if (!isClosed) {
          emit(state.copyWith(savedPayment: payment));
        }
      } on Object catch (error, stackTrace) {
        addError(error, stackTrace);
        if (isClosed) return;
        emit(state.copyWith(isSaveFailed: true));
        return;
      }
    }
    if (_isClosing || isClosed || state.cancelStatus != EdcCancelStatus.none) {
      return _markNotCharged();
    }

    _isSaleOpen = true;
    _hasTerminalStarted = false;
    _isListening = true;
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
          onDone: () {
            if (!isClosed) {
              add(const EdcPaymentExecutionStreamEnded());
            }
          },
        );
  }

  Future<void> _markNotCharged() => _unpaidLeg.closeIfUnpaid(PaymentLegState.failed);

  Future<void> _onFrameReceived(
    EdcPaymentExecutionFrameReceived event,
    Emitter<EdcPaymentExecutionState> emit,
  ) async {
    if (isClosed) return;
    final frame = event.frame;
    _hasTerminalStarted |= frame.phase != EdcTerminalPhase.disconnected;
    if (state.isCancelPending) {
      return _onFrameAfterCancel(frame, emit);
    }
    _isSaleOpen = !endsEdcSale(frame.phase);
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

  Future<void> _onFrameAfterCancel(EdcFrame frame, Emitter<EdcPaymentExecutionState> emit) async {
    if (endsEdcSale(frame.phase)) {
      _isSaleOpen = false;
      _cancelTimer?.cancel();
      final isCharged = frame.phase == EdcTerminalPhase.approved;
      emit(
        state.copyWith(
          approvedFrame: isCharged ? frame : null,
          cancelStatus: isCharged ? EdcCancelStatus.charged : EdcCancelStatus.cancelled,
        ),
      );
      if (!isCharged) {
        await _markNotCharged();
      }
      return;
    }
    if (frame.phase == EdcTerminalPhase.disconnected) {
      _emitUnconfirmed(emit);
    }
  }

  void _emitUnconfirmed(Emitter<EdcPaymentExecutionState> emit) {
    _cancelTimer?.cancel();
    if (state.cancelStatus == EdcCancelStatus.cancelling) {
      emit(state.copyWith(cancelStatus: EdcCancelStatus.unconfirmed));
    }
  }

  void _onStreamEnded(
    EdcPaymentExecutionStreamEnded event,
    Emitter<EdcPaymentExecutionState> emit,
  ) {
    _isListening = false;
    _emitUnconfirmed(emit);
  }

  void _onCancelTimedOut(
    EdcPaymentExecutionCancelTimedOut event,
    Emitter<EdcPaymentExecutionState> emit,
  ) => _emitUnconfirmed(emit);

  void _onStreamErrorReceived(
    EdcPaymentExecutionStreamErrorReceived event,
    Emitter<EdcPaymentExecutionState> emit,
  ) {
    if (isClosed) return;
    if (state.isCancelPending) {
      _emitUnconfirmed(emit);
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
    if (state.isApproved || state.cancelStatus == EdcCancelStatus.cancelling) {
      return;
    }
    if (!_isSaleOpen) {
      emit(state.copyWith(cancelStatus: EdcCancelStatus.cancelled));
      return _markNotCharged();
    }
    emit(state.copyWith(cancelStatus: EdcCancelStatus.cancelling));
    _cancelTimer?.cancel();
    _cancelTimer = Timer(cancelTimeout, () {
      if (!isClosed) {
        add(const EdcPaymentExecutionCancelTimedOut());
      }
    });
    try {
      await _edcDriver.cancelActiveSale();
    } on Object catch (error, stackTrace) {
      addError(error, stackTrace);
      if (isClosed) return;
      _emitUnconfirmed(emit);
      return;
    }
    if (isClosed || _isListening || !state.isCancelPending) {
      return;
    }
    if (_hasTerminalStarted) {
      _emitUnconfirmed(emit);
      return;
    }
    _cancelTimer?.cancel();
    _isSaleOpen = false;
    emit(state.copyWith(cancelStatus: EdcCancelStatus.cancelled));
    await _markNotCharged();
  }

  @override
  Future<void> close() async {
    _isClosing = true;
    _cancelTimer?.cancel();
    if (_isSaleOpen && state.cancelStatus == EdcCancelStatus.none) {
      unawaited(_edcDriver.cancelActiveSale().onError(addError));
    }
    if (!_isSaleOpen && !state.isApproved) {
      await _markNotCharged();
    }
    await _saleSubscription?.cancel();
    _saleSubscription = null;
    return super.close();
  }
}
