import 'package:aegistill_mpos/core/time/dual_clock.dart';

final class FakeDualClock implements DualClock {
  FakeDualClock({
    int initialServerSyncedMs = 1735000000000,
    int initialMonotonicMs = 0,
    int initialClockDriftMs = 0,
  }) : _serverSyncedMs = initialServerSyncedMs,
       _monotonicMs = initialMonotonicMs,
       _clockDriftMs = initialClockDriftMs;

  int _serverSyncedMs;
  int _monotonicMs;
  int _clockDriftMs;

  @override
  int get serverSyncedMs => _serverSyncedMs;

  @override
  int get monotonicMs => _monotonicMs;

  @override
  int get clockDriftMs => _clockDriftMs;

  set clockDriftMs(int driftMs) {
    _clockDriftMs = driftMs;
  }

  void advanceMs(int deltaMs) {
    if (deltaMs < 0) {
      throw ArgumentError.value(deltaMs, 'deltaMs', 'Monotonic clock cannot move backwards');
    }
    _monotonicMs += deltaMs;
    _serverSyncedMs += deltaMs;
  }

  void jumpWallClockMs(int deltaMs) {
    _serverSyncedMs += deltaMs;
    _clockDriftMs += deltaMs;
  }

  @override
  void syncServerTime(int serverEpochMs) {
    _serverSyncedMs = serverEpochMs;
    _clockDriftMs = 0;
  }
}
