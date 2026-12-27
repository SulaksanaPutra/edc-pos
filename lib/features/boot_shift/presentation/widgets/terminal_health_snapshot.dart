import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/integrity_check_status.dart';
import 'package:flutter/foundation.dart';

export 'package:aegistill_mpos/features/boot_shift/presentation/widgets/edc_health_status.dart';
export 'package:aegistill_mpos/features/boot_shift/presentation/widgets/integrity_check_status.dart';
export 'package:aegistill_mpos/features/boot_shift/presentation/widgets/peripheral_health_snapshot.dart';

/// Maximum acceptable absolute server clock drift in milliseconds (2.0s).
const int kMaxClockDriftMs = 2000;

/// Immutable snapshot of the 4 core integrity checks and attestation TTL.
@immutable
class TerminalIntegritySnapshot {
  const TerminalIntegritySnapshot({
    required this.deviceIntegrity,
    required this.hardwareSimBinding,
    required this.serverClockDriftMs,
    required this.walUnresolvedCount,
    required this.attestationTtlHours,
    this.isChecking = false,
  });

  /// Default nominal snapshot for initial hydration states.
  const TerminalIntegritySnapshot.nominal({
    this.serverClockDriftMs = 200,
    this.walUnresolvedCount = 0,
    this.attestationTtlHours = 23,
  }) : deviceIntegrity = IntegrityCheckStatus.verified,
       hardwareSimBinding = IntegrityCheckStatus.verified,
       isChecking = false;

  final IntegrityCheckStatus deviceIntegrity;
  final IntegrityCheckStatus hardwareSimBinding;
  final int serverClockDriftMs;
  final int walUnresolvedCount;
  final int attestationTtlHours;
  final bool isChecking;

  /// Clamped non-negative count of unresolved WAL transactions.
  int get safeWalUnresolvedCount => walUnresolvedCount < 0 ? 0 : walUnresolvedCount;

  /// Status derived from `safeWalUnresolvedCount == 0`.
  IntegrityCheckStatus get walStatus {
    if (isChecking) {
      return IntegrityCheckStatus.checking;
    }
    return safeWalUnresolvedCount == 0
        ? IntegrityCheckStatus.verified
        : IntegrityCheckStatus.warning;
  }

  /// Status derived from `serverClockDriftMs <= 2000ms`.
  IntegrityCheckStatus get clockSyncStatus {
    if (isChecking) {
      return IntegrityCheckStatus.checking;
    }
    return serverClockDriftMs.abs() <= kMaxClockDriftMs
        ? IntegrityCheckStatus.verified
        : IntegrityCheckStatus.warning;
  }

  /// Integer-only formatted clock drift string (e.g. `Synced · +/-0.2s`).
  String get clockSyncLabel {
    if (isChecking) {
      return 'Checking...';
    }
    final absMs = serverClockDriftMs.abs();
    if (absMs > kMaxClockDriftMs) {
      return 'Skew Exceeds 2.0s';
    }
    final seconds = absMs ~/ 1000;
    final tenths = (absMs % 1000) ~/ 100;
    return 'Synced · +/-$seconds.${tenths}s';
  }

  /// Human-readable WAL journal status label without file offsets.
  String get walLabel {
    if (isChecking) {
      return 'Checking...';
    }
    final pending = safeWalUnresolvedCount;
    if (pending == 0) {
      return 'Clean · 0 pending';
    }
    return '$pending unresolved';
  }

  /// Centered attestation TTL footer caption.
  String get attestationTtlLabel {
    if (attestationTtlHours <= 0) {
      return 'Attestation token expired';
    }
    final unit = attestationTtlHours == 1 ? 'hour' : 'hours';
    return 'Attestation token valid for $attestationTtlHours $unit';
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TerminalIntegritySnapshot &&
            other.deviceIntegrity == deviceIntegrity &&
            other.hardwareSimBinding == hardwareSimBinding &&
            other.serverClockDriftMs == serverClockDriftMs &&
            other.walUnresolvedCount == walUnresolvedCount &&
            other.attestationTtlHours == attestationTtlHours &&
            other.isChecking == isChecking;
  }

  @override
  int get hashCode => Object.hash(
    deviceIntegrity,
    hardwareSimBinding,
    serverClockDriftMs,
    walUnresolvedCount,
    attestationTtlHours,
    isChecking,
  );
}
