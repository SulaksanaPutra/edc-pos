import 'dart:io';

import 'package:aegistill_mpos/adapters/gateway/system_dual_clock_adapter.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeStopwatch implements Stopwatch {
  int elapsedMs = 0;
  bool _running = false;

  void advance(int deltaMs) {
    elapsedMs += deltaMs;
  }

  @override
  int get elapsedMilliseconds => elapsedMs;

  @override
  int get elapsedMicroseconds => elapsedMs * 1000;

  @override
  int get elapsedTicks => elapsedMs;

  @override
  Duration get elapsed => Duration(milliseconds: elapsedMs);

  @override
  int get frequency => 1000;

  @override
  bool get isRunning => _running;

  @override
  void reset() {
    elapsedMs = 0;
  }

  @override
  void start() {
    _running = true;
  }

  @override
  void stop() {
    _running = false;
  }
}

void main() {
  group('SystemDualClock', () {
    test('starts stopwatch automatically and guarantees non-decreasing monotonicMs', () {
      final sw = _FakeStopwatch();
      final clock = SystemDualClock(stopwatch: sw, wallClockMsProvider: () => 1735000000000);

      expect(sw.isRunning, isTrue);
      expect(clock.monotonicMs, 0);

      sw.advance(1500);
      expect(clock.monotonicMs, 1500);

      sw.elapsedMs = 900;
      expect(clock.monotonicMs, 1500);

      sw.elapsedMs = 2100;
      expect(clock.monotonicMs, 2100);
    });

    test('tracks serverSyncedMs drift separately from wall clock jumps', () {
      final sw = _FakeStopwatch();
      var wallMs = 1735000000000;
      final clock = SystemDualClock(stopwatch: sw, wallClockMsProvider: () => wallMs);

      final serverEpochMs = wallMs + 12000;
      clock.syncServerTime(serverEpochMs);

      expect(clock.clockDriftMs, 12000);
      expect(clock.serverSyncedMs, serverEpochMs);

      wallMs += const Duration(hours: 4).inMilliseconds;
      sw.advance(5000);

      expect(clock.monotonicMs, 5000);
      expect(clock.serverSyncedMs, serverEpochMs + 5000);
      expect(clock.clockDriftMs, 12000);
    });

    test('syncFromHttpDate parses valid RFC 7231 date and ignores malformed values', () {
      final sw = _FakeStopwatch();
      const expectedUtc = '2026-12-23T11:00:00Z';
      final expectedMs = DateTime.parse(expectedUtc).millisecondsSinceEpoch;
      final clock = SystemDualClock(stopwatch: sw, wallClockMsProvider: () => expectedMs - 3000);

      final rfc7231 = HttpDate.format(DateTime.parse(expectedUtc));
      expect(clock.syncFromHttpDate(rfc7231), isTrue);
      expect(clock.clockDriftMs, 3000);
      expect(clock.serverSyncedMs, expectedMs);

      expect(clock.syncFromHttpDate(null), isFalse);
      expect(clock.syncFromHttpDate('   '), isFalse);
      expect(clock.syncFromHttpDate('not-a-valid-date'), isFalse);
      expect(clock.clockDriftMs, 3000);
    });
  });
}
