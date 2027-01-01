import 'package:flutter_test/flutter_test.dart';
import 'package:pos/features/supervisor_console/application/void_refund_engine.dart';

void main() {
  const engine = VoidRefundEngine();

  test('enforces FIN-07 mutual exclusion between Void (OPEN) and Refund (SETTLED)', () {
    final blockedVoid = engine.executeVoid(
      batchOpen: false,
      currentVersion: 1,
      originalAmountMinor: 111000,
      originalTaxMinor: 11000,
    );
    expect(blockedVoid.accepted, isFalse);
    expect(blockedVoid.errorCode, VoidRefundEngine.errBatchSettled);

    final okVoid = engine.executeVoid(
      batchOpen: true,
      currentVersion: 1,
      originalAmountMinor: 111000,
      originalTaxMinor: 11000,
    );
    expect(okVoid.accepted, isTrue);
    expect(okVoid.mdrPenaltyMinor, 0);
    expect(okVoid.remainingRefundableMinor, 0);
  });

  test('rejects concurrent OCC refund races and enforces card refund velocity guard', () {
    final occRace = engine.executeRefund(
      batchOpen: false,
      expectedVersion: 1,
      currentVersion: 2,
      originalAmountMinor: 111000,
      originalTaxMinor: 11000,
      refundableRemainingMinor: 111000,
      requestedRefundMinor: 55500,
      recentCardRefundCountInWindow: 0,
      isCardRail: true,
    );
    expect(occRace.accepted, isFalse);
    expect(occRace.errorCode, VoidRefundEngine.errConcurrentRefund);

    final velocityBlock = engine.executeRefund(
      batchOpen: false,
      expectedVersion: 2,
      currentVersion: 2,
      originalAmountMinor: 111000,
      originalTaxMinor: 11000,
      refundableRemainingMinor: 111000,
      requestedRefundMinor: 55500,
      recentCardRefundCountInWindow: 3,
      isCardRail: true,
    );
    expect(velocityBlock.accepted, isFalse);
    expect(velocityBlock.errorCode, VoidRefundEngine.errVelocityExceeded);

    final partialRefund = engine.executeRefund(
      batchOpen: false,
      expectedVersion: 2,
      currentVersion: 2,
      originalAmountMinor: 111000,
      originalTaxMinor: 11000,
      refundableRemainingMinor: 111000,
      requestedRefundMinor: 55500,
      recentCardRefundCountInWindow: 1,
      isCardRail: true,
    );
    expect(partialRefund.accepted, isTrue);
    expect(partialRefund.nextVersion, 3);
    expect(partialRefund.remainingRefundableMinor, 55500);
    expect(partialRefund.proRataTaxMinor, 5500);
  });

  test('repeated refunds return exactly the tax that was charged', () {
    var remaining = 100;
    var taxReturned = 0;
    for (final amount in <int>[33, 33, 34]) {
      final result = engine.executeRefund(
        batchOpen: false,
        expectedVersion: 1,
        currentVersion: 1,
        originalAmountMinor: 100,
        originalTaxMinor: 11,
        refundableRemainingMinor: remaining,
        requestedRefundMinor: amount,
        recentCardRefundCountInWindow: 0,
        isCardRail: false,
      );
      expect(result.accepted, isTrue);
      remaining = result.remainingRefundableMinor;
      taxReturned += result.proRataTaxMinor;
    }
    expect(remaining, 0);
    expect(taxReturned, 11);
  });
}
