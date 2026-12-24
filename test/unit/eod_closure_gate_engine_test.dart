import 'package:aegistill_mpos/features/supervisor_console/application/eod_closure_gate_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = EodClosureGateEngine();

  test('hard-blocks EOD when open exceptions or held orders exist', () {
    final blockedByExc = engine.settleShift(
      openExceptionCount: 1,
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

  test('locks variance closure to EOD_VARIANCE_APPROVED and computes Prior Drop carryover', () {
    final blockedVariance = engine.settleShift(
      openExceptionCount: 0,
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
