import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

enum ActivePaymentPhase {
  idle,
  readingChip,
  authorizing,
  unknownTimeout,
  compensating;

  bool get isLocked => switch (this) {
    ActivePaymentPhase.idle => false,
    ActivePaymentPhase.readingChip ||
    ActivePaymentPhase.authorizing ||
    ActivePaymentPhase.unknownTimeout ||
    ActivePaymentPhase.compensating => true,
  };

  String get label => switch (this) {
    ActivePaymentPhase.idle => 'IDLE',
    ActivePaymentPhase.readingChip => 'READING_CHIP',
    ActivePaymentPhase.authorizing => 'AUTHORIZING',
    ActivePaymentPhase.unknownTimeout => 'UNKNOWN_TIMEOUT',
    ActivePaymentPhase.compensating => 'COMPENSATING',
  };
}

class SingleFlightNavGuard extends ChangeNotifier {
  SingleFlightNavGuard({ActivePaymentPhase initialPhase = ActivePaymentPhase.idle})
    : _phase = initialPhase;

  ActivePaymentPhase _phase;

  ActivePaymentPhase get phase => _phase;

  bool get isLocked => _phase.isLocked;

  set phase(ActivePaymentPhase next) {
    if (_phase == next) {
      return;
    }
    _phase = next;
    notifyListeners();
  }

  void unlock() {
    phase = ActivePaymentPhase.idle;
  }

  String? evaluateRedirect(String targetLocation) {
    if (isLocked && targetLocation != AegisRoutes.payment) {
      return AegisRoutes.payment;
    }
    return null;
  }

  String? redirect(BuildContext context, GoRouterState state) {
    return evaluateRedirect(state.matchedLocation);
  }
}
