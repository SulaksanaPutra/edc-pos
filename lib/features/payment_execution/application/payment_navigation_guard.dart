import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';

/// Single-flight navigation guard for Module 03 payment execution (`#59`, `UI-03`).
final class PaymentNavigationGuard {
  const PaymentNavigationGuard._();

  /// Returns `true` when back navigation and route exits MUST be hard-locked
  /// during chip reading, issuer authorization, unknown timeout, or compensation.
  static bool isSingleFlightLocked({
    required PaymentLegState legState,
    bool isReadingChip = false,
  }) {
    if (isReadingChip) {
      return true;
    }
    return switch (legState) {
      PaymentLegState.inFlight ||
      PaymentLegState.unknownTimeout ||
      PaymentLegState.compensating => true,
      PaymentLegState.initiated ||
      PaymentLegState.held ||
      PaymentLegState.paid ||
      PaymentLegState.settled ||
      PaymentLegState.reversed ||
      PaymentLegState.failed ||
      PaymentLegState.expired => false,
    };
  }

  /// Returns a redirect target when navigation away from [activeRoute] is blocked.
  static String? redirectIfLocked({
    required bool isLocked,
    required String activeRoute,
    required String requestedRoute,
  }) {
    if (!isLocked || requestedRoute == activeRoute) {
      return null;
    }
    return activeRoute;
  }
}
