import 'package:aegistill_mpos/core/session/session_context.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Identifiers for the 4 core Spec 01 pre-flight integrity checks.
enum IntegrityCheckId { deviceIntegrity, hardwareSimBinding, serverClockSync, walClean }

/// Individual check evaluation status.
enum IntegrityCheckStatus { pending, checking, passed, warning, failed }

/// Aggregate pre-flight boot gate outcome.
enum PreFlightOverallStatus {
  initial,
  evaluating,
  ready,
  clockSkewBlocked,
  walUnresolved,
  fatalLockdown,
}

/// Immutable outcome for a single pre-flight integrity check.
@immutable
class IntegrityCheckResult extends Equatable {
  const IntegrityCheckResult({
    required this.id,
    required this.status,
    required this.summary,
    this.detail,
  });

  final IntegrityCheckId id;
  final IntegrityCheckStatus status;
  final String summary;
  final String? detail;

  @override
  List<Object?> get props => <Object?>[id, status, summary, detail];
}

/// Events handled by [PreFlightIntegrityBloc].
sealed class PreFlightIntegrityEvent extends Equatable {
  const PreFlightIntegrityEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Runs all 4 core pre-flight integrity checks.
final class PreFlightCheckRequested extends PreFlightIntegrityEvent {
  const PreFlightCheckRequested();
}

/// Synchronizes [DualClock] against trusted server epoch and re-evaluates.
final class PreFlightClockResyncRequested extends PreFlightIntegrityEvent {
  const PreFlightClockResyncRequested();
}

/// Immutable state emitted by [PreFlightIntegrityBloc].
@immutable
class PreFlightIntegrityState extends Equatable {
  const PreFlightIntegrityState({
    required this.overallStatus,
    required this.checks,
    this.clockDriftMs = 0,
    this.unresolvedWalCount = 0,
    this.isZeroized = false,
    this.failureReason,
  });

  factory PreFlightIntegrityState.initial() => PreFlightIntegrityState(
    overallStatus: PreFlightOverallStatus.initial,
    checks: _buildPendingChecks(IntegrityCheckStatus.pending),
  );

  final PreFlightOverallStatus overallStatus;
  final List<IntegrityCheckResult> checks;
  final int clockDriftMs;
  final int unresolvedWalCount;
  final bool isZeroized;
  final String? failureReason;

  bool get isReady => overallStatus == PreFlightOverallStatus.ready;
  bool get isClockSkewBlocked => overallStatus == PreFlightOverallStatus.clockSkewBlocked;
  bool get isWalUnresolved => overallStatus == PreFlightOverallStatus.walUnresolved;
  bool get isFatalLockdown => overallStatus == PreFlightOverallStatus.fatalLockdown;
  bool get canOpenShift => isReady && !isZeroized;

  IntegrityCheckResult? checkById(IntegrityCheckId id) {
    for (final check in checks) {
      if (check.id == id) {
        return check;
      }
    }
    return null;
  }

  static List<IntegrityCheckResult> _buildPendingChecks(IntegrityCheckStatus status) {
    final label = status == IntegrityCheckStatus.checking ? 'Checking' : 'Pending';
    return <IntegrityCheckResult>[
      IntegrityCheckResult(id: IntegrityCheckId.deviceIntegrity, status: status, summary: label),
      IntegrityCheckResult(id: IntegrityCheckId.hardwareSimBinding, status: status, summary: label),
      IntegrityCheckResult(id: IntegrityCheckId.serverClockSync, status: status, summary: label),
      IntegrityCheckResult(id: IntegrityCheckId.walClean, status: status, summary: label),
    ];
  }

  @override
  List<Object?> get props => <Object?>[
    overallStatus,
    checks,
    clockDriftMs,
    unresolvedWalCount,
    isZeroized,
    failureReason,
  ];
}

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
        checks: PreFlightIntegrityState._buildPendingChecks(IntegrityCheckStatus.checking),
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
        checks: PreFlightIntegrityState._buildPendingChecks(IntegrityCheckStatus.checking),
        clockDriftMs: state.clockDriftMs,
      ),
    );
    await _evaluate(emit, resyncClock: true);
  }

  Future<void> _evaluate(Emitter<PreFlightIntegrityState> emit, {required bool resyncClock}) async {
    final attestation = await _attestationPort.verifyIntegrity();
    if (resyncClock) {
      _clock.syncServerTime(attestation.serverEpochMs);
    }
    final unresolvedLegs = await _walRepository.getUnresolvedLegs();

    final clockDriftMs = _clock.clockDriftMs;
    final effectiveDriftMs = resyncClock
        ? clockDriftMs
        : (clockDriftMs.abs() >= attestation.deviceClockDriftMs.abs()
              ? clockDriftMs
              : attestation.deviceClockDriftMs);
    final isClockInSync = effectiveDriftMs.abs() <= maxClockSkewMs;
    final isWalClean = unresolvedLegs.isEmpty;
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
            : '${unresolvedLegs.length} Unconfirmed Payment(s) Found',
      ),
    ];

    if (isFatal) {
      _sessionContext.zeroize();
      emit(
        PreFlightIntegrityState(
          overallStatus: PreFlightOverallStatus.fatalLockdown,
          checks: checks,
          clockDriftMs: effectiveDriftMs,
          unresolvedWalCount: unresolvedLegs.length,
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
          unresolvedWalCount: unresolvedLegs.length,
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
          unresolvedWalCount: unresolvedLegs.length,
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
