import 'package:aegistill_mpos/features/supervisor_console/application/eod_closure_decision.dart';

/// Pure-Dart EOD hard closure gate & atomic batch settlement engine (`#81`).
class EodClosureGateEngine {
  const EodClosureGateEngine();

  static const String errOpenExceptions = 'ERR_OPEN_EXCEPTIONS_BLOCK_EOD';
  static const String errHeldOrders = 'ERR_HELD_ORDERS_BLOCK_EOD';
  static const String errSupervisorPinRequired = 'ERR_SUPERVISOR_PIN_REQUIRED';
  static const String errVarianceReasonRequired = 'ERR_EOD_VARIANCE_APPROVAL_REQUIRED';
  static const String varianceReasonCode = 'EOD_VARIANCE_APPROVED';

  /// Evaluates hygiene gates, variance approval, atomic PAID->SETTLED transition, and Prior Drop.
  EodClosureDecision settleShift({
    required int openExceptionCount,
    required int heldOrderCount,
    required int netRailVarianceMinor,
    required int cashVarianceMinor,
    required bool supervisorPinVerified,
    required String? reasonCode,
    required List<String> paidLegIds,
    required int countedClosingCashMinor,
    required int cashDropMinor,
  }) {
    if (openExceptionCount > 0) {
      return const EodClosureDecision(
        allowed: false,
        blockReasonCode: errOpenExceptions,
        settledLegIds: <String>[],
        priorDropCarryoverMinor: 0,
        walCheckpointed: false,
      );
    }
    if (heldOrderCount > 0) {
      return const EodClosureDecision(
        allowed: false,
        blockReasonCode: errHeldOrders,
        settledLegIds: <String>[],
        priorDropCarryoverMinor: 0,
        walCheckpointed: false,
      );
    }
    if (!supervisorPinVerified) {
      return const EodClosureDecision(
        allowed: false,
        blockReasonCode: errSupervisorPinRequired,
        settledLegIds: <String>[],
        priorDropCarryoverMinor: 0,
        walCheckpointed: false,
      );
    }
    final hasVariance = netRailVarianceMinor != 0 || cashVarianceMinor != 0;
    if (hasVariance && reasonCode != varianceReasonCode) {
      return const EodClosureDecision(
        allowed: false,
        blockReasonCode: errVarianceReasonRequired,
        settledLegIds: <String>[],
        priorDropCarryoverMinor: 0,
        walCheckpointed: false,
      );
    }
    final carryover = countedClosingCashMinor - cashDropMinor;
    return EodClosureDecision(
      allowed: true,
      blockReasonCode: '',
      settledLegIds: List<String>.unmodifiable(paidLegIds),
      priorDropCarryoverMinor: carryover < 0 ? 0 : carryover,
      walCheckpointed: true,
    );
  }
}
