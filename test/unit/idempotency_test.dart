import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/domain/fsm/idempotency_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('IdempotencyGuard (FIN-05, FIN-06)', () {
    test('mints valid unique UUIDv7 keys per submission', () {
      final clock = FakeDualClock(initialMonotonicMs: 1000);
      final guard = IdempotencyGuard(clock: clock);

      final first = guard.evaluate(intentScope: 'order-1');
      expect(first.isAllowed, isTrue);
      final firstKey = first.idempotencyKey;
      expect(firstKey, isNotNull);
      expect(IdempotencyGuard.isValidUuidV7(firstKey ?? ''), isTrue);
      expect(guard.hasSeenKey(firstKey ?? ''), isTrue);

      clock.advanceMs(750);
      final second = guard.evaluate(intentScope: 'order-1');
      expect(second.isAllowed, isTrue);
      expect(second.idempotencyKey, isNot(equals(firstKey)));
      expect(IdempotencyGuard.isValidUuidV7(second.idempotencyKey ?? ''), isTrue);
    });

    test('coalesces duplicate taps strictly within 750ms monotonic window', () {
      final clock = FakeDualClock(initialMonotonicMs: 5000);
      final guard = IdempotencyGuard(clock: clock);

      expect(guard.evaluate(intentScope: 'pay-btn').isAllowed, isTrue);

      clock.advanceMs(749);
      final coalesced = guard.evaluate(intentScope: 'pay-btn');
      expect(coalesced.status, equals(IdempotencyStatus.coalesced));
      expect(coalesced.remainingDebounceMs, equals(1));

      clock.advanceMs(1);
      final allowedAfterWindow = guard.evaluate(intentScope: 'pay-btn');
      expect(allowedAfterWindow.isAllowed, isTrue);
    });

    test('ignores wall-clock jumps when evaluating 750ms debounce', () {
      final clock = FakeDualClock(initialMonotonicMs: 10000);
      final guard = IdempotencyGuard(clock: clock);

      expect(guard.evaluate(intentScope: 'pay-btn').isAllowed, isTrue);
      clock.jumpWallClockMs(60000);

      final stillCoalesced = guard.evaluate(intentScope: 'pay-btn');
      expect(stillCoalesced.status, equals(IdempotencyStatus.coalesced));
      expect(stillCoalesced.remainingDebounceMs, equals(750));
    });

    test('rejects invalid and duplicate explicit UUIDv7 keys', () {
      final clock = FakeDualClock(initialMonotonicMs: 1000);
      final guard = IdempotencyGuard(clock: clock);

      final invalid = guard.evaluate(intentScope: 'order-2', explicitKey: 'not-a-uuid-v7');
      expect(invalid.status, equals(IdempotencyStatus.invalidKey));

      const validV7 = '01950000-0000-7000-8000-000000000099';
      final accepted = guard.evaluate(intentScope: 'order-2', explicitKey: validV7);
      expect(accepted.isAllowed, isTrue);
      expect(accepted.idempotencyKey, equals(validV7));

      guard.clearScopeDebounce('order-2');
      final duplicate = guard.evaluate(intentScope: 'order-2', explicitKey: validV7);
      expect(duplicate.status, equals(IdempotencyStatus.duplicateKey));
    });
  });
}
