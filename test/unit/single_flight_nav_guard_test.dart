import 'package:aegistill_mpos/app/navigation/aegis_routes.dart';
import 'package:aegistill_mpos/app/navigation/single_flight_nav_guard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SingleFlightNavGuard', () {
    test('starts unlocked and permits all route transitions', () {
      final guard = SingleFlightNavGuard();
      expect(guard.phase, ActivePaymentPhase.idle);
      expect(guard.isLocked, isFalse);
      expect(guard.evaluateRedirect(AegisRoutes.register), isNull);
      expect(guard.evaluateRedirect(AegisRoutes.receipt), isNull);
      expect(guard.evaluateRedirect(AegisRoutes.supervisor), isNull);
    });

    test('blocks navigation away from /payment during locked phases', () {
      final guard = SingleFlightNavGuard();
      const lockedPhases = <ActivePaymentPhase>[
        ActivePaymentPhase.readingChip,
        ActivePaymentPhase.authorizing,
        ActivePaymentPhase.unknownTimeout,
        ActivePaymentPhase.compensating,
      ];

      for (final phase in lockedPhases) {
        guard.phase = phase;
        expect(guard.isLocked, isTrue);
        expect(guard.evaluateRedirect(AegisRoutes.payment), isNull);
        expect(guard.evaluateRedirect(AegisRoutes.register), AegisRoutes.payment);
        expect(guard.evaluateRedirect(AegisRoutes.boot), AegisRoutes.payment);
        expect(guard.evaluateRedirect(AegisRoutes.receipt), AegisRoutes.payment);
        expect(guard.evaluateRedirect(AegisRoutes.supervisor), AegisRoutes.payment);
      }
    });

    test('notifies listeners on phase transitions and ignores duplicates', () {
      final guard = SingleFlightNavGuard();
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
