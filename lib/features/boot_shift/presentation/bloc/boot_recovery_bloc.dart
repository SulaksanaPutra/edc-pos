import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/ledger/single_payment_completer.dart';
import 'package:pos/domain/ledger/unpaid_code_canceller.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:pos/features/boot_shift/application/set_aside_payment.dart';
import 'package:pos/features/boot_shift/application/unresolved_payment_review.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_event.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_state.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:uuid/uuid.dart';

export 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_event.dart';
export 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_state.dart';

class BootRecoveryBloc extends Bloc<BootRecoveryEvent, BootRecoveryState> {
  BootRecoveryBloc({
    required WalRepositoryPort walRepository,
    required PaymentGatewayPort paymentGateway,
    required DualClock dualClock,
    required String terminalId,
    required Future<bool> Function(String orderId) closeSplitPayment,
    Uuid uuid = const Uuid(),
    bool autoStartTicker = true,
  }) : _walRepository = walRepository,
       _paymentGateway = paymentGateway,
       _dualClock = dualClock,
       _closeSplitPayment = closeSplitPayment,
       _uuid = uuid,
       _autoStartTicker = autoStartTicker,
       super(BootRecoveryState(terminalId: terminalId)) {
    on<BootRecoveryWalScanned>(_onWalScanned);
    on<BootRecoveryBypassTimerRefreshed>(_onBypassTimerRefreshed);
    on<BootRecoveryLegReconciliationRequested>(_onLegReconciliationRequested);
    on<BootRecoverySupervisorBypassConfirmed>(_onSupervisorBypassConfirmed);
  }

  final WalRepositoryPort _walRepository;
  final PaymentGatewayPort _paymentGateway;
  final DualClock _dualClock;
  final Future<bool> Function(String orderId) _closeSplitPayment;
  final Uuid _uuid;
  final bool _autoStartTicker;

  int? _startedAtMonotonicMs;
  Timer? _ticker;

  static bool isDirtyBootState(PaymentLegState state) {
    return state == PaymentLegState.inFlight ||
        state == PaymentLegState.unknownTimeout ||
        state == PaymentLegState.compensating ||
        state == PaymentLegState.held;
  }

  Future<void> _onWalScanned(BootRecoveryWalScanned event, Emitter<BootRecoveryState> emit) async {
    emit(
      state.copyWith(
        phase: BootRecoveryPhase.scanning,
        statusMessage: const Notice(NoticeCode.recoveryScanning),
        clearErrorMessage: true,
      ),
    );
    final rawLegs = await _walRepository.getUnresolvedLegs();
    if (isClosed) {
      return;
    }
    final dirtyLegs = rawLegs
        .where((leg) => isDirtyBootState(leg.fsmState))
        .toList(growable: false);
    if (dirtyLegs.isEmpty) {
      _stopTicker();
      emit(
        state.copyWith(
          phase: BootRecoveryPhase.resolved,
          unresolvedLegs: const <PaymentLeg>[],
          statusMessage: const Notice(NoticeCode.recoveryNone),
          clearErrorMessage: true,
        ),
      );
      return;
    }
    _startedAtMonotonicMs = _dualClock.monotonicMs;
    _startTickerIfEnabled();
    emit(
      state.copyWith(
        phase: BootRecoveryPhase.unresolved,
        unresolvedLegs: List<PaymentLeg>.unmodifiable(<PaymentLeg>[
          ...dirtyLegs.where((leg) => leg.fsmState != PaymentLegState.held),
          ...dirtyLegs.where((leg) => leg.fsmState == PaymentLegState.held),
        ]),
        elapsedMonotonicMs: 0,
        statusMessage: const Notice(NoticeCode.recoveryDetected),
        clearErrorMessage: true,
      ),
    );
  }

  void _onBypassTimerRefreshed(
    BootRecoveryBypassTimerRefreshed event,
    Emitter<BootRecoveryState> emit,
  ) {
    final refreshed = _currentElapsedMonotonicMs();
    if (refreshed != null && refreshed != state.elapsedMonotonicMs) {
      emit(state.copyWith(elapsedMonotonicMs: refreshed));
    }
  }

  int? _currentElapsedMonotonicMs() {
    final startedMs = _startedAtMonotonicMs;
    if (startedMs == null) {
      return null;
    }
    final elapsed = _dualClock.monotonicMs - startedMs;
    return elapsed < 0 ? 0 : elapsed;
  }

  Future<void> _onLegReconciliationRequested(
    BootRecoveryLegReconciliationRequested event,
    Emitter<BootRecoveryState> emit,
  ) async {
    final leg = state.activeLeg;
    if (leg == null) {
      return;
    }
    emit(
      state.copyWith(
        phase: BootRecoveryPhase.inquiring,
        elapsedMonotonicMs: _currentElapsedMonotonicMs() ?? state.elapsedMonotonicMs,
        statusMessage: const Notice(NoticeCode.recoveryInquiring),
        clearErrorMessage: true,
      ),
    );
    if (leg.fsmState == PaymentLegState.held) {
      await _retryHeldSplit(leg, emit);
      return;
    }
    try {
      final result = await UnpaidCodeCanceller(
        walRepository: _walRepository,
        paymentGateway: _paymentGateway,
      ).checkOrCancel(leg);
      if (isClosed) {
        return;
      }
      final nextState = result.state == PaymentLegState.settled
          ? PaymentLegState.paid
          : result.state;
      final isCommitReady =
          nextState == PaymentLegState.paid ||
          nextState == PaymentLegState.reversed ||
          nextState == PaymentLegState.failed ||
          nextState == PaymentLegState.expired;
      if (!isCommitReady) {
        _emitInquiryFailed(emit, NoticeCode.recoveryStillPending);
        return;
      }
      if (result.serverEventSeq <= leg.serverEventSeq) {
        _emitInquiryFailed(emit, NoticeCode.recoveryStale);
        return;
      }
      final transitioned =
          PaymentLegFsm.applyTransition(
            leg: leg,
            next: nextState,
            incomingSeq: result.serverEventSeq,
            updatedAtServerMs: _dualClock.serverSyncedMs,
          ).copyWith(
            gatewayIntentId: result.gatewayIntentId ?? leg.gatewayIntentId,
            approvalCode: result.approvalCode ?? leg.approvalCode,
          );
      if (nextState != PaymentLegState.paid) {
        await SinglePaymentCompleter(_walRepository).closeUnpaidLeg(transitioned);
      } else {
        await SinglePaymentCompleter(_walRepository).completePaidLeg(transitioned);
      }
      if (isClosed) {
        return;
      }
      _emitLegResolved(
        emit,
        nextState == PaymentLegState.paid
            ? NoticeCode.recoveryResolvedPaid
            : NoticeCode.recoveryResolvedUnpaid,
      );
    } on Exception {
      if (isClosed) {
        return;
      }
      _emitInquiryFailed(emit, NoticeCode.recoveryUnreachable);
    }
  }

  Future<void> _retryHeldSplit(PaymentLeg leg, Emitter<BootRecoveryState> emit) async {
    final isClosedOut = await _closeSplitPayment(leg.orderId);
    if (isClosed) {
      return;
    }
    if (isClosedOut) {
      _emitLegResolved(emit, NoticeCode.recoveryNone);
      return;
    }
    _emitInquiryFailed(emit, NoticeCode.recoveryUnreachable);
  }

  void _emitInquiryFailed(Emitter<BootRecoveryState> emit, NoticeCode code) => emit(
    state.copyWith(
      phase: BootRecoveryPhase.inquiryFailed,
      elapsedMonotonicMs: _currentElapsedMonotonicMs() ?? state.elapsedMonotonicMs,
      errorMessage: Notice(code),
    ),
  );

  void _emitLegResolved(Emitter<BootRecoveryState> emit, NoticeCode doneMessage) {
    final remaining = state.unresolvedLegs.skip(1).toList(growable: false);
    final isDone = remaining.isEmpty;
    if (isDone) {
      _stopTicker();
    }
    emit(
      state.copyWith(
        phase: isDone ? BootRecoveryPhase.resolved : BootRecoveryPhase.unresolved,
        unresolvedLegs: List<PaymentLeg>.unmodifiable(remaining),
        resolvedCount: state.resolvedCount + 1,
        elapsedMonotonicMs: _currentElapsedMonotonicMs() ?? state.elapsedMonotonicMs,
        statusMessage: isDone
            ? Notice(doneMessage)
            : Notice(NoticeCode.recoveryRemaining, count: remaining.length),
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> _onSupervisorBypassConfirmed(
    BootRecoverySupervisorBypassConfirmed event,
    Emitter<BootRecoveryState> emit,
  ) async {
    final elapsed = _currentElapsedMonotonicMs() ?? state.elapsedMonotonicMs;
    final currentState = elapsed == state.elapsedMonotonicMs
        ? state
        : state.copyWith(elapsedMonotonicMs: elapsed);
    if (elapsed != state.elapsedMonotonicMs) {
      emit(currentState);
    }
    if (!currentState.canBypass) {
      return;
    }
    final elevation = event.elevation;
    if (elevation.reasonCode != StructuredReasonCode.bootRecoveryDeferred) return;
    final leg = currentState.activeLeg;
    if (leg == null) {
      return;
    }
    final eventId = _uuid.v7();
    await _walRepository.saveExceptionEvent(
      unresolvedPaymentReview(
        id: eventId,
        leg: leg,
        createdAtServerMs: _dualClock.serverSyncedMs,
        supervisorId: elevation.supervisorId,
      ),
    );
    await _walRepository.updatePaymentLeg(
      setAsidePayment(leg, updatedAtServerMs: _dualClock.serverSyncedMs),
    );
    if (isClosed) {
      return;
    }
    _stopTicker();
    emit(
      state.copyWith(
        phase: BootRecoveryPhase.bypassed,
        statusMessage: Notice(NoticeCode.recoveryDeferred, name: elevation.supervisorName),
        deferredExceptionId: eventId,
        clearErrorMessage: true,
      ),
    );
  }

  void _startTickerIfEnabled() {
    if (!_autoStartTicker) {
      return;
    }
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!isClosed) {
        add(const BootRecoveryBypassTimerRefreshed());
      }
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  Future<void> close() {
    _stopTicker();
    return super.close();
  }
}
