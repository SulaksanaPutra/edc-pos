import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/integrity_check_status.dart';
import 'package:flutter/foundation.dart';

export 'package:aegistill_mpos/features/boot_shift/presentation/widgets/edc_health_status.dart';
export 'package:aegistill_mpos/features/boot_shift/presentation/widgets/integrity_check_status.dart';
export 'package:aegistill_mpos/features/boot_shift/presentation/widgets/peripheral_health_snapshot.dart';

const int kMaxClockDriftMs = 2000;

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

  int get safeWalUnresolvedCount => walUnresolvedCount < 0 ? 0 : walUnresolvedCount;

  IntegrityCheckStatus get walStatus {
    if (isChecking) {
      return IntegrityCheckStatus.checking;
    }
    return safeWalUnresolvedCount == 0
        ? IntegrityCheckStatus.verified
        : IntegrityCheckStatus.warning;
  }

  IntegrityCheckStatus get clockSyncStatus {
    if (isChecking) {
      return IntegrityCheckStatus.checking;
    }
    return serverClockDriftMs.abs() <= kMaxClockDriftMs
        ? IntegrityCheckStatus.verified
        : IntegrityCheckStatus.warning;
  }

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
