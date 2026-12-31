import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_record.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_policy.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_event.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:pos/ports/wal_repository_port.dart';

export 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_event.dart';
export 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';

class PinLockoutBloc extends Bloc<PinLockoutEvent, PinLockoutState> {
  PinLockoutBloc({
    required DualClock dualClock,
    required WalRepositoryPort walRepository,
    required this.terminalId,
    required this.currency,
    this.scope = PinAttemptScope.supervisor,
    PinAttemptLog? attemptLog,
    String? overrideSigningSecret,
    Duration tickInterval = const Duration(milliseconds: 250),
    bool autoStartTicker = true,
  }) : _dualClock = dualClock,
       _walRepository = walRepository,
       _overrideSigningSecret = overrideSigningSecret,
       _tickInterval = tickInterval,
       _autoStartTicker = autoStartTicker,
       _attemptLog = attemptLog,
       super(_restoredState(attemptLog, scope, dualClock.monotonicMs)) {
    on<PinLockoutFailedAttemptRecorded>(_onFailedAttemptRecorded);
    on<PinLockoutSuccessRecorded>(_onSuccessRecorded);
    on<PinLockoutCountdownRefreshed>(_onCountdownRefreshed);
    on<PinLockoutSupervisorOverrideQrSubmitted>(_onSupervisorOverrideQrSubmitted);
    if (state.isTemporaryLockout) {
      _ensureTicker();
    }
  }

  final DualClock _dualClock;
  final WalRepositoryPort _walRepository;
  final String terminalId;
  final Currency currency;
  final PinAttemptScope scope;
  final PinAttemptLog? _attemptLog;
  final String? _overrideSigningSecret;
  final Duration _tickInterval;
  final bool _autoStartTicker;

  Timer? _ticker;

  static PinLockoutState _restoredState(PinAttemptLog? log, PinAttemptScope scope, int nowMs) {
    if (log == null) {
      return const PinLockoutState();
    }
    final record = log.read(scope);
    final tier = log.activeTier(scope, nowMonotonicMs: nowMs);
    final lockedUntilMs = tier == PinLockoutTier.unlocked ? null : record.lockedUntilMonotonicMs;
    return PinLockoutState(
      consecutiveFailures: record.failures,
      tier: tier,
      lockoutUntilMonotonicMs: lockedUntilMs,
      remainingMs: lockedUntilMs == null ? 0 : lockedUntilMs - nowMs,
    );
  }

  @override
  void onChange(Change<PinLockoutState> change) {
    super.onChange(change);
    _attemptLog?.save(
      scope,
      PinAttemptRecord(
        failures: change.nextState.consecutiveFailures,
        lockedUntilMonotonicMs: change.nextState.lockoutUntilMonotonicMs,
      ),
    );
  }

  void _onFailedAttemptRecorded(
    PinLockoutFailedAttemptRecorded event,
    Emitter<PinLockoutState> emit,
  ) {
    if (state.isHardLockdown) {
      return;
    }

    final nextFailures = state.consecutiveFailures + 1;
    final nextTier = PinLockoutPolicy.tierForFailures(nextFailures);
    final durationMs = PinLockoutPolicy.durationMsForTier(nextTier);

    if (nextTier == PinLockoutTier.hardLockdown) {
      _stopTicker();
      emit(
        state.copyWith(
          consecutiveFailures: nextFailures,
          tier: PinLockoutTier.hardLockdown,
          clearLockoutUntil: true,
          remainingMs: 0,
          clearInlineWarning: true,
          clearOverrideError: true,
          shakeKey: state.shakeKey + 1,
        ),
      );
      return;
    }

    if (durationMs != null && durationMs > 0) {
      final untilMs = _dualClock.monotonicMs + durationMs;
      emit(
        state.copyWith(
          consecutiveFailures: nextFailures,
          tier: nextTier,
          lockoutUntilMonotonicMs: untilMs,
          remainingMs: durationMs,
          clearInlineWarning: true,
          clearOverrideError: true,
          shakeKey: state.shakeKey + 1,
        ),
      );
      _ensureTicker();
      return;
    }

    emit(
      state.copyWith(
        consecutiveFailures: nextFailures,
        tier: PinLockoutTier.inlineWarning,
        clearLockoutUntil: true,
        remainingMs: 0,
        inlineWarning: PinLockoutPolicy.inlineWarningForFailures(nextFailures),
        clearOverrideError: true,
        shakeKey: state.shakeKey + 1,
      ),
    );
  }

  void _onSuccessRecorded(PinLockoutSuccessRecorded event, Emitter<PinLockoutState> emit) {
    if (state.isKeypadLocked) {
      return;
    }
    _stopTicker();
    emit(
      state.copyWith(
        consecutiveFailures: 0,
        tier: PinLockoutTier.unlocked,
        clearLockoutUntil: true,
        remainingMs: 0,
        clearInlineWarning: true,
        clearOverrideError: true,
      ),
    );
  }

  void _onCountdownRefreshed(PinLockoutCountdownRefreshed event, Emitter<PinLockoutState> emit) {
    final untilMs = state.lockoutUntilMonotonicMs;
    if (!state.isTemporaryLockout || untilMs == null) {
      return;
    }

    final remaining = untilMs - _dualClock.monotonicMs;
    if (remaining <= 0) {
      _stopTicker();
      emit(
        state.copyWith(
          tier: PinLockoutTier.unlocked,
          clearLockoutUntil: true,
          remainingMs: 0,
          clearInlineWarning: true,
          clearOverrideError: true,
        ),
      );
      return;
    }

    if (remaining != state.remainingMs) {
      emit(state.copyWith(remainingMs: remaining));
    }
  }

  Future<void> _onSupervisorOverrideQrSubmitted(
    PinLockoutSupervisorOverrideQrSubmitted event,
    Emitter<PinLockoutState> emit,
  ) async {
    final signingSecret = _overrideSigningSecret;
    if (signingSecret == null || signingSecret.isEmpty) {
      emit(state.copyWith(overrideError: const Notice(NoticeCode.overrideNotSetUp)));
      return;
    }
    final verification = PinLockoutPolicy.verifySignedPayload(
      rawPayload: event.rawPayload,
      expectedTerminalId: terminalId,
      signingSecret: signingSecret,
      usedNonces: state.usedNonces,
    );

    final payload = verification.payload;
    if (!verification.isValid || payload == null) {
      emit(
        state.copyWith(
          overrideError: Notice(verification.failureReason ?? NoticeCode.overrideRejected),
        ),
      );
      return;
    }

    final nowServerMs = _dualClock.serverSyncedMs;
    final auditEvent = ExceptionEvent(
      id: 'audit-pin-override-$terminalId-${payload.nonce}',
      type: ExceptionType.stuckCompensation,
      gatewayRef: 'SUPERVISOR_OVERRIDE_QR:${payload.nonce}',
      amountMinor: Money.zero(currency),
      status: ExceptionStatus.resolved,
      resolvedBySupervisorId: payload.supervisorId,
      createdAtServerMs: nowServerMs,
      resolvedAtServerMs: nowServerMs,
    );
    await _walRepository.saveExceptionEvent(auditEvent);
    if (isClosed) return;

    _stopTicker();
    final updatedNonces = Set<String>.unmodifiable(<String>{...state.usedNonces, payload.nonce});
    emit(
      state.copyWith(
        consecutiveFailures: 0,
        tier: PinLockoutTier.unlocked,
        clearLockoutUntil: true,
        remainingMs: 0,
        clearInlineWarning: true,
        clearOverrideError: true,
        lastClearedBySupervisorId: payload.supervisorId,
        lastClearedNonce: payload.nonce,
        usedNonces: updatedNonces,
      ),
    );
  }

  void _ensureTicker() {
    if (!_autoStartTicker || _ticker != null) {
      return;
    }
    _ticker = Timer.periodic(_tickInterval, (_) {
      if (!isClosed) {
        add(const PinLockoutCountdownRefreshed());
      }
    });
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  Future<void> close() async {
    _stopTicker();
    return super.close();
  }
}
