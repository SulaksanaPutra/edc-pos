import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FakeDualClock', () {
    test('advances monotonic and server-synced times together', () {
      final clock = FakeDualClock(initialMonotonicMs: 1000)..advanceMs(5000);
      expect(clock.monotonicMs, equals(6000));
      expect(clock.serverSyncedMs, equals(1735000005000));
    });

    test('monotonicMs stays invariant across backward wall-clock jumps', () {
      final clock = FakeDualClock(initialMonotonicMs: 25000)..jumpWallClockMs(-3600000);
      expect(clock.monotonicMs, equals(25000));
      expect(clock.serverSyncedMs, equals(1734996400000));
      expect(clock.clockDriftMs, equals(-3600000));
    });

    test('syncServerTime resets clock drift to zero', () {
      final clock = FakeDualClock(initialClockDriftMs: 5000)..syncServerTime(1735000123456);
      expect(clock.serverSyncedMs, equals(1735000123456));
      expect(clock.clockDriftMs, equals(0));
    });

    test('rejects negative monotonic advance', () {
      final clock = FakeDualClock();
      expect(() => clock.advanceMs(-1), throwsArgumentError);
    });
  });
}
