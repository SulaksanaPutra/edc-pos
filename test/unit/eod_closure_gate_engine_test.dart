import 'package:flutter_test/flutter_test.dart';
import 'package:pos/features/supervisor_console/application/eod_closure_decision.dart';
import 'package:pos/features/supervisor_console/application/eod_closure_gate_engine.dart';

void main() {
  const engine = EodClosureGateEngine();

  test('hard-blocks EOD when open exceptions or held orders exist', () {
    final blockedByExc = engine.settleShift(
      openExceptionCount: 1,
      unfinishedPaymentCount: 0,
      heldOrderCount: 0,
      netRailVarianceMinor: 0,
      cashVarianceMinor: 0,
      supervisorPinVerified: true,
      reasonCode: null,
      paidLegIds: const <String>['LEG-1'],
      countedClosingCashMinor: 500000,
      cashDropMinor: 300000,
    );
    expect(blockedByExc.allowed, isFalse);
    expect(blockedByExc.blockReasonCode, EodClosureGateEngine.errOpenExceptions);

    final blockedByHeld = engine.settleShift(
      openExceptionCount: 0,
      unfinishedPaymentCount: 0,
      heldOrderCount: 2,
      netRailVarianceMinor: 0,
      cashVarianceMinor: 0,
      supervisorPinVerified: true,
      reasonCode: null,
      paidLegIds: const <String>['LEG-1'],
      countedClosingCashMinor: 500000,
      cashDropMinor: 300000,
    );
    expect(blockedByHeld.allowed, isFalse);
    expect(blockedByHeld.blockReasonCode, EodClosureGateEngine.errHeldOrders);
  });

  test('blocks EOD when the same payment is listed twice', () {
    for (final legIds in const <List<String>>[
      <String>['LEG-1', 'LEG-1'],
      <String>['LEG-1', 'LEG-2', 'LEG-1'],
    ]) {
      final decision = engine.settleShift(
        openExceptionCount: 0,
        unfinishedPaymentCount: 0,
        heldOrderCount: 0,
        netRailVarianceMinor: 0,
        cashVarianceMinor: 0,
        supervisorPinVerified: true,
        reasonCode: null,
        paidLegIds: legIds,
        countedClosingCashMinor: 500000,
        cashDropMinor: 300000,
      );
      expect(decision.allowed, isFalse);
      expect(decision.blockReasonCode, EodClosureGateEngine.errDuplicatePaidLegs);
      expect(decision.settledLegIds, isEmpty);
    }
  });

  test('blocks EOD without a supervisor PIN or with an impossible cash drop', () {
    EodClosureDecision settle({required bool pinVerified, required int cashDropMinor}) =>
        engine.settleShift(
          openExceptionCount: 0,
          unfinishedPaymentCount: 0,
          heldOrderCount: 0,
          netRailVarianceMinor: 0,
          cashVarianceMinor: 0,
          supervisorPinVerified: pinVerified,
          reasonCode: null,
          paidLegIds: const <String>['LEG-1'],
          countedClosingCashMinor: 500000,
          cashDropMinor: cashDropMinor,
        );

    expect(
      settle(pinVerified: false, cashDropMinor: 300000).blockReasonCode,
      EodClosureGateEngine.errSupervisorPinRequired,
    );
    for (final cashDropMinor in const <int>[-1, 500001]) {
      expect(
        settle(pinVerified: true, cashDropMinor: cashDropMinor).blockReasonCode,
        EodClosureGateEngine.errInvalidCashDrop,
      );
    }
  });

  test('locks variance closure to EOD_VARIANCE_APPROVED and computes Prior Drop carryover', () {
    final blockedVariance = engine.settleShift(
      openExceptionCount: 0,
      unfinishedPaymentCount: 0,
      heldOrderCount: 0,
      netRailVarianceMinor: 0,
      cashVarianceMinor: -5000,
      supervisorPinVerified: true,
      reasonCode: 'OTHER',
      paidLegIds: const <String>['LEG-1'],
      countedClosingCashMinor: 495000,
      cashDropMinor: 300000,
    );
    expect(blockedVariance.allowed, isFalse);
    expect(blockedVariance.blockReasonCode, EodClosureGateEngine.errVarianceReasonRequired);

    final ok = engine.settleShift(
      openExceptionCount: 0,
      unfinishedPaymentCount: 0,
      heldOrderCount: 0,
      netRailVarianceMinor: 0,
      cashVarianceMinor: -5000,
      supervisorPinVerified: true,
      reasonCode: EodClosureGateEngine.varianceReasonCode,
      paidLegIds: const <String>['LEG-1', 'LEG-2'],
      countedClosingCashMinor: 495000,
      cashDropMinor: 300000,
    );
    expect(ok.allowed, isTrue);
    expect(ok.settledLegIds, const <String>['LEG-1', 'LEG-2']);
    expect(ok.priorDropCarryoverMinor, 195000);
    expect(ok.walCheckpointed, isTrue);
  });
}
