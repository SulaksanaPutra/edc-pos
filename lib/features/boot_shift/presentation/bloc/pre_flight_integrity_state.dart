import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';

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

/// Immutable state emitted by `PreFlightIntegrityBloc`.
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
    checks: buildPendingChecks(IntegrityCheckStatus.pending),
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

  static List<IntegrityCheckResult> buildPendingChecks(IntegrityCheckStatus status) {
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
