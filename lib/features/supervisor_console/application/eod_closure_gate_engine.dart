import 'package:pos/features/supervisor_console/application/eod_closure_decision.dart';

final class EodClosureGateEngine {
  const EodClosureGateEngine();

  static const String errOpenExceptions = 'ERR_OPEN_EXCEPTIONS_BLOCK_EOD';
  static const String errUnfinishedPayments = 'ERR_UNFINISHED_PAYMENTS_BLOCK_EOD';
  static const String errHeldOrders = 'ERR_HELD_ORDERS_BLOCK_EOD';
  static const String errSupervisorPinRequired = 'ERR_SUPERVISOR_PIN_REQUIRED';
  static const String errVarianceReasonRequired = 'ERR_EOD_VARIANCE_APPROVAL_REQUIRED';
  static const String errInvalidCashDrop = 'ERR_CASH_DROP_EXCEEDS_COUNTED';
  static const String errDuplicatePaidLegs = 'ERR_DUPLICATE_PAID_LEG_IDS';
  static const String varianceReasonCode = 'EOD_VARIANCE_APPROVED';

  EodClosureDecision settleShift({
    required int openExceptionCount,
    required int unfinishedPaymentCount,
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
    if (unfinishedPaymentCount > 0) {
      return const EodClosureDecision(
        allowed: false,
        blockReasonCode: errUnfinishedPayments,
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
    if (cashDropMinor < 0 || cashDropMinor > countedClosingCashMinor) {
      return const EodClosureDecision(
        allowed: false,
        blockReasonCode: errInvalidCashDrop,
        settledLegIds: <String>[],
        priorDropCarryoverMinor: 0,
        walCheckpointed: false,
      );
    }
    if (paidLegIds.toSet().length != paidLegIds.length) {
      return const EodClosureDecision(
        allowed: false,
        blockReasonCode: errDuplicatePaidLegs,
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
      priorDropCarryoverMinor: carryover,
      walCheckpointed: true,
    );
  }
}
