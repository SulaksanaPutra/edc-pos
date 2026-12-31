import 'package:flutter/foundation.dart';
import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/features/boot_shift/presentation/widgets/integrity_check_status.dart';

export 'package:pos/features/boot_shift/presentation/widgets/edc_health_status.dart';
export 'package:pos/features/boot_shift/presentation/widgets/integrity_check_status.dart';
export 'package:pos/features/boot_shift/presentation/widgets/peripheral_health_snapshot.dart';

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

  String clockSyncLabel(BootShiftStrings strings) {
    if (isChecking) {
      return strings.checking;
    }
    final absMs = serverClockDriftMs.abs();
    if (absMs > kMaxClockDriftMs) {
      return strings.skewExceeds;
    }
    final seconds = absMs ~/ 1000;
    final tenths = (absMs % 1000) ~/ 100;
    return strings.syncedWithin('$seconds.$tenths');
  }

  String walLabel(BootShiftStrings strings) {
    if (isChecking) {
      return strings.checking;
    }
    final pending = safeWalUnresolvedCount;
    if (pending == 0) {
      return strings.cleanPending;
    }
    return strings.unresolved(pending);
  }

  String attestationTtlLabel(BootShiftStrings strings) {
    if (attestationTtlHours <= 0) {
      return strings.securityCheckExpired;
    }
    return strings.securityCheckValid(attestationTtlHours);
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
