import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/routes.dart';

void main() {
  group('PaymentNavGuard', () {
    test('starts unlocked and permits all route transitions', () {
      final guard = PaymentNavGuard();
      expect(guard.phase, ActivePaymentPhase.idle);
      expect(guard.isLocked, isFalse);
      expect(guard.evaluateRedirect(Routes.register), isNull);
      expect(guard.evaluateRedirect(Routes.receipt), isNull);
      expect(guard.evaluateRedirect(Routes.supervisor), isNull);
    });

    test('blocks navigation away from /payment during locked phases', () {
      final guard = PaymentNavGuard();
      const lockedPhases = <ActivePaymentPhase>[
        ActivePaymentPhase.readingChip,
        ActivePaymentPhase.authorizing,
        ActivePaymentPhase.unknownTimeout,
        ActivePaymentPhase.compensating,
      ];

      for (final phase in lockedPhases) {
        guard.phase = phase;
        expect(guard.isLocked, isTrue);
        expect(guard.evaluateRedirect(Routes.payment), isNull);
        expect(guard.evaluateRedirect(Routes.register), Routes.payment);
        expect(guard.evaluateRedirect(Routes.boot), Routes.payment);
        expect(guard.evaluateRedirect(Routes.receipt), Routes.payment);
        expect(guard.evaluateRedirect(Routes.supervisor), Routes.payment);
      }
    });

    test('notifies listeners on phase transitions and ignores duplicates', () {
      final guard = PaymentNavGuard();
      var notifications = 0;
      guard
        ..addListener(() {
          notifications += 1;
        })
        ..phase = ActivePaymentPhase.readingChip
        ..phase = ActivePaymentPhase.readingChip
        ..unlock();
      expect(notifications, 2);
      expect(guard.isLocked, isFalse);
    });
  });
}
