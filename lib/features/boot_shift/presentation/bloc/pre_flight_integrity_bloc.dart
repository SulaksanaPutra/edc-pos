import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/utils/session_context.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pre_flight_integrity_event.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pre_flight_integrity_state.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

export 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pre_flight_integrity_event.dart';
export 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pre_flight_integrity_state.dart';

/// Evaluates the 4 core pre-flight integrity checks, enforces server clock
/// skew blocking (> 2000ms), and triggers defensive session zeroization on
/// fatal device/SIM compromise.
class PreFlightIntegrityBloc extends Bloc<PreFlightIntegrityEvent, PreFlightIntegrityState> {
  PreFlightIntegrityBloc({
    required AttestationPort attestationPort,
    required DualClock clock,
    required WalRepositoryPort walRepository,
    required SessionContext sessionContext,
  }) : _attestationPort = attestationPort,
       _clock = clock,
       _walRepository = walRepository,
       _sessionContext = sessionContext,
       super(PreFlightIntegrityState.initial()) {
    on<PreFlightCheckRequested>(_onCheckRequested);
    on<PreFlightClockResyncRequested>(_onClockResyncRequested);
  }

  /// Maximum permitted absolute drift between terminal and server clock (2.0s).
  static const int maxClockSkewMs = 2000;

  final AttestationPort _attestationPort;
  final DualClock _clock;
  final WalRepositoryPort _walRepository;
  final SessionContext _sessionContext;

  Future<void> _onCheckRequested(
    PreFlightCheckRequested event,
    Emitter<PreFlightIntegrityState> emit,
  ) async {
    emit(
      PreFlightIntegrityState(
        overallStatus: PreFlightOverallStatus.evaluating,
        checks: PreFlightIntegrityState.buildPendingChecks(IntegrityCheckStatus.checking),
      ),
    );
    await _evaluate(emit, resyncClock: false);
  }

  Future<void> _onClockResyncRequested(
    PreFlightClockResyncRequested event,
    Emitter<PreFlightIntegrityState> emit,
  ) async {
    emit(
      PreFlightIntegrityState(
        overallStatus: PreFlightOverallStatus.evaluating,
        checks: PreFlightIntegrityState.buildPendingChecks(IntegrityCheckStatus.checking),
        clockDriftMs: state.clockDriftMs,
      ),
    );
    await _evaluate(emit, resyncClock: true);
  }

  Future<void> _evaluate(Emitter<PreFlightIntegrityState> emit, {required bool resyncClock}) async {
    final AttestationResult attestation;
    final int unresolvedCount;
    try {
      attestation = await _attestationPort.verifyIntegrity();
      final isFatalEarly = !attestation.isDeviceTrusted || !attestation.isSimBound;
      if (resyncClock && !isFatalEarly) {
        _clock.syncServerTime(attestation.serverEpochMs);
      }
      unresolvedCount = (await _walRepository.getUnresolvedLegs()).length;
    } on Exception {
      _sessionContext.zeroize();
      if (isClosed) return;
      emit(
        PreFlightIntegrityState(
          overallStatus: PreFlightOverallStatus.fatalLockdown,
          checks: PreFlightIntegrityState.buildPendingChecks(IntegrityCheckStatus.failed),
          clockDriftMs: _clock.clockDriftMs,
          failureReason: 'Pre-flight integrity check failed unexpectedly.',
        ),
      );
      return;
    }

    final clockDriftMs = _clock.clockDriftMs;
    final effectiveDriftMs = resyncClock
        ? clockDriftMs
        : (clockDriftMs.abs() >= attestation.deviceClockDriftMs.abs()
              ? clockDriftMs
              : attestation.deviceClockDriftMs);
    final isClockInSync = effectiveDriftMs.abs() <= maxClockSkewMs;
    final isWalClean = unresolvedCount == 0;
    final isFatal = !attestation.isDeviceTrusted || !attestation.isSimBound;

    final checks = <IntegrityCheckResult>[
      IntegrityCheckResult(
        id: IntegrityCheckId.deviceIntegrity,
        status: attestation.isDeviceTrusted
            ? IntegrityCheckStatus.passed
            : IntegrityCheckStatus.failed,
        summary: attestation.isDeviceTrusted
            ? 'Hardware Attested & Secure'
            : 'Security Violation: Tampered Device',
        detail: attestation.isDeviceTrusted ? null : attestation.failureReason,
      ),
      IntegrityCheckResult(
        id: IntegrityCheckId.hardwareSimBinding,
        status: attestation.isSimBound ? IntegrityCheckStatus.passed : IntegrityCheckStatus.failed,
        summary: attestation.isSimBound
            ? 'Hardware Key & ICCID Validated'
            : 'Hardware ID Mismatch Detected',
        detail: attestation.isSimBound ? null : attestation.failureReason,
      ),
      IntegrityCheckResult(
        id: IntegrityCheckId.serverClockSync,
        status: isClockInSync ? IntegrityCheckStatus.passed : IntegrityCheckStatus.failed,
        summary: isClockInSync ? 'Monotonic Offset Verified' : 'Drift Exceeds Policy (>2.0s)',
        detail: 'drift=${effectiveDriftMs}ms',
      ),
      IntegrityCheckResult(
        id: IntegrityCheckId.walClean,
        status: isWalClean ? IntegrityCheckStatus.passed : IntegrityCheckStatus.warning,
        summary: isWalClean
            ? 'WAL Clean: 0 Dangling Intents'
            : '$unresolvedCount Unconfirmed Payment(s) Found',
      ),
    ];

    if (isFatal) {
      _sessionContext.zeroize();
      emit(
        PreFlightIntegrityState(
          overallStatus: PreFlightOverallStatus.fatalLockdown,
          checks: checks,
          clockDriftMs: effectiveDriftMs,
          unresolvedWalCount: unresolvedCount,
          isZeroized: true,
          failureReason: attestation.failureReason ?? 'FATAL_INTEGRITY_VIOLATION',
        ),
      );
      return;
    }

    if (!isClockInSync) {
      emit(
        PreFlightIntegrityState(
          overallStatus: PreFlightOverallStatus.clockSkewBlocked,
          checks: checks,
          clockDriftMs: effectiveDriftMs,
          unresolvedWalCount: unresolvedCount,
          failureReason: 'CLOCK_SKEW_EXCEEDED',
        ),
      );
      return;
    }

    if (!isWalClean) {
      emit(
        PreFlightIntegrityState(
          overallStatus: PreFlightOverallStatus.walUnresolved,
          checks: checks,
          clockDriftMs: effectiveDriftMs,
          unresolvedWalCount: unresolvedCount,
        ),
      );
      return;
    }

    emit(
      PreFlightIntegrityState(
        overallStatus: PreFlightOverallStatus.ready,
        checks: checks,
        clockDriftMs: effectiveDriftMs,
      ),
    );
  }
}
