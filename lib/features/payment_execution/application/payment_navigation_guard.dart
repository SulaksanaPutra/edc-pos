import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';

final class PaymentNavigationGuard {
  const PaymentNavigationGuard._();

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
