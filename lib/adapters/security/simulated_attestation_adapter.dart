import 'dart:async';

import 'package:aegistill_mpos/adapters/chaos/fault_injection_registry.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';

/// Simulated staging [AttestationPort] reacting to [FaultInjectionRegistry].
///
/// Must never be transitively imported by `lib/main_production.dart` (SEC-01).
class SimulatedAttestationAdapter implements AttestationPort {
  SimulatedAttestationAdapter({
    FaultInjectionRegistry? faultRegistry,
    DualClock? clock,
    this.clockSkewFaultMs = 7200000,
    this.overrideTokenPrefix = 'AEGIS-OVR.',
  }) : _faultRegistry = faultRegistry ?? FaultInjectionRegistry(),
       _clock = clock ?? FakeDualClock() {
    _faultSubscription = _faultRegistry.changes.listen((_) {
      _emitSnapshot();
    });
  }

  final FaultInjectionRegistry _faultRegistry;
  final DualClock _clock;
  final int clockSkewFaultMs;
  final String overrideTokenPrefix;

  final StreamController<AttestationResult> _statusController =
      StreamController<AttestationResult>.broadcast();
  StreamSubscription<Set<ChaosFaultId>>? _faultSubscription;

  /// Reactive stream of attestation integrity snapshots when faults change.
  Stream<AttestationResult> get statusStream => _statusController.stream;

  @override
  Future<AttestationResult> verifyIntegrity() async => _buildSnapshot();

  @override
  Future<bool> verifySupervisorOverrideQr(String signedToken) async {
    if (_faultRegistry.hasRootedDeviceSimSwap) {
      return false;
    }
    final trimmed = signedToken.trim();
    if (trimmed.isEmpty || trimmed.startsWith('INVALID')) {
      return false;
    }
    return trimmed.startsWith(overrideTokenPrefix);
  }

  /// Releases stream and fault-registry subscription resources.
  Future<void> dispose() async {
    await _faultSubscription?.cancel();
    await _statusController.close();
  }

  AttestationResult _buildSnapshot() {
    final driftMs = _faultRegistry.hasSkewDeviceClock ? clockSkewFaultMs : _clock.clockDriftMs;

    if (_faultRegistry.hasRootedDeviceSimSwap) {
      return AttestationResult(
        isDeviceTrusted: false,
        isSimBound: false,
        serverEpochMs: _clock.serverSyncedMs,
        deviceClockDriftMs: driftMs,
        failureReason: 'SEC_ROOTED_SIM_SWAP',
      );
    }

    if (_faultRegistry.hasMidFlightKycFreeze) {
      return AttestationResult(
        isDeviceTrusted: false,
        isSimBound: true,
        serverEpochMs: _clock.serverSyncedMs,
        deviceClockDriftMs: driftMs,
        failureReason: 'SEC_KYC_FREEZE',
      );
    }

    if (_faultRegistry.hasForcedAppUpdateMidPayment) {
      return AttestationResult(
        isDeviceTrusted: false,
        isSimBound: true,
        serverEpochMs: _clock.serverSyncedMs,
        deviceClockDriftMs: driftMs,
        failureReason: 'SEC_FORCED_APP_UPDATE',
      );
    }

    return AttestationResult(
      isDeviceTrusted: true,
      isSimBound: true,
      serverEpochMs: _clock.serverSyncedMs,
      deviceClockDriftMs: driftMs,
    );
  }

  void _emitSnapshot() {
    if (!_statusController.isClosed) {
      _statusController.add(_buildSnapshot());
    }
  }
}
