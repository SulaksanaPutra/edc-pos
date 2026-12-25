import 'dart:async';

import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/exception_event.dart';
import 'package:aegistill_mpos/domain/enums/exception_status.dart';
import 'package:aegistill_mpos/domain/enums/exception_type.dart';
import 'package:aegistill_mpos/features/boot_shift/application/pin_lockout_policy.dart';
import 'package:aegistill_mpos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Unified monotonic PIN lockout Cubit shared across Shift Open (01A),
/// SupervisorElevationModal, and TerminalLockModal.
///
/// Drives all countdowns strictly from [DualClock.monotonicMs] so OS wall-clock
/// tampering (backward or forward jumps) never shortens or bypasses lockouts.
class PinLockoutCubit extends Cubit<PinLockoutState> {
  PinLockoutCubit({
    required DualClock dualClock,
    required WalRepositoryPort walRepository,
    required this.terminalId,
    required String overrideSigningSecret,
    Duration tickInterval = const Duration(milliseconds: 250),
    bool autoStartTicker = true,
  }) : _dualClock = dualClock,
       _walRepository = walRepository,
       _overrideSigningSecret = overrideSigningSecret,
       _tickInterval = tickInterval,
       _autoStartTicker = autoStartTicker,
       super(const PinLockoutState());

  final DualClock _dualClock;
  final WalRepositoryPort _walRepository;
  final String terminalId;
  final String _overrideSigningSecret;
  final Duration _tickInterval;
  final bool _autoStartTicker;

  Timer? _ticker;

  /// Records a failed PIN entry and transitions along the ADR-0004 ladder.
  void recordFailedAttempt() {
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

  /// Clears consecutive failures after a successful PIN authentication
  /// (no-op while locked out or in Hard Lockdown).
  void recordSuccess() {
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

  /// Re-evaluates remaining temporary lockout duration strictly from
  /// [DualClock.monotonicMs]. Hard Lockdown never expires on tick.
  void refreshCountdown() {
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

  /// Verifies a signed single-use Supervisor Override QR, rejects replayed nonces,
  /// writes a WAL audit event, resets consecutive failures, and restores PIN entry.
  Future<bool> submitSupervisorOverrideQr(String rawPayload) async {
    final verification = PinLockoutPolicy.verifySignedPayload(
      rawPayload: rawPayload,
      expectedTerminalId: terminalId,
      signingSecret: _overrideSigningSecret,
      usedNonces: state.usedNonces,
    );

    final payload = verification.payload;
    if (!verification.isValid || payload == null) {
      emit(
        state.copyWith(
          overrideError: verification.failureReason ?? 'Supervisor Override QR rejected.',
        ),
      );
      return false;
    }

    final nowServerMs = _dualClock.serverSyncedMs;
    final auditEvent = ExceptionEvent(
      id: 'audit-pin-override-$terminalId-${payload.nonce}',
      type: ExceptionType.stuckCompensation,
      gatewayRef: 'SUPERVISOR_OVERRIDE_QR:${payload.nonce}',
      amountMinor: 0,
      status: ExceptionStatus.resolved,
      resolvedBySupervisorId: payload.supervisorId,
      createdAtServerMs: nowServerMs,
      resolvedAtServerMs: nowServerMs,
    );
    await _walRepository.saveExceptionEvent(auditEvent);
    if (isClosed) return false;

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
    return true;
  }

  void _ensureTicker() {
    if (!_autoStartTicker || _ticker != null) {
      return;
    }
    _ticker = Timer.periodic(_tickInterval, (_) => refreshCountdown());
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
