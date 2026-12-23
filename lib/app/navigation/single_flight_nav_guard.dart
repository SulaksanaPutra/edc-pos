import 'package:aegistill_mpos/app/navigation/aegis_routes.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Active single-flight payment leg phases governing route navigation locks.
enum ActivePaymentPhase {
  idle,
  readingChip,
  authorizing,
  unknownTimeout,
  compensating;

  /// Returns true when navigation away from `/payment` must be blocked (UI-03).
  bool get isLocked => switch (this) {
    ActivePaymentPhase.idle => false,
    ActivePaymentPhase.readingChip ||
    ActivePaymentPhase.authorizing ||
    ActivePaymentPhase.unknownTimeout ||
    ActivePaymentPhase.compensating => true,
  };

  /// Human-readable phase label for shell status indicators.
  String get label => switch (this) {
    ActivePaymentPhase.idle => 'IDLE',
    ActivePaymentPhase.readingChip => 'READING_CHIP',
    ActivePaymentPhase.authorizing => 'AUTHORIZING',
    ActivePaymentPhase.unknownTimeout => 'UNKNOWN_TIMEOUT',
    ActivePaymentPhase.compensating => 'COMPENSATING',
  };
}

/// Reactive GoRouter redirect guard enforcing single-flight payment safety.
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

  /// Releases the single-flight navigation lock.
  void unlock() {
    phase = ActivePaymentPhase.idle;
  }

  /// Pure redirect evaluator suitable for unit testing without BuildContext.
  String? evaluateRedirect(String targetLocation) {
    if (isLocked && targetLocation != AegisRoutes.payment) {
      return AegisRoutes.payment;
    }
    return null;
  }

  /// GoRouter redirect callback blocking departure from `/payment` while locked.
  String? redirect(BuildContext context, GoRouterState state) {
    return evaluateRedirect(state.matchedLocation);
  }
}
