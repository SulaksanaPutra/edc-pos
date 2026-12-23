import 'package:aegistill_mpos/domain/financial/discount_mode.dart';
import 'package:aegistill_mpos/domain/financial/idr_formatter.dart';
import 'package:aegistill_mpos/domain/financial/idr_rounding.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_calculator.dart';
import 'package:aegistill_mpos/domain/financial/pos_invariants.dart';
import 'package:aegistill_mpos/domain/value_objects/money_idr.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MoneyIdr', () {
    test('supports integer arithmetic, comparisons, and equality', () {
      const a = MoneyIdr(100000);
      const b = MoneyIdr(50000);

      expect(a + b, const MoneyIdr(150000));
      expect(a - b, const MoneyIdr(50000));
      expect(-b, const MoneyIdr(-50000));
      expect((-b).abs(), b);
      expect(b * 3, const MoneyIdr(150000));
      expect(a > b, isTrue);
      expect(b < a, isTrue);
      expect(a >= const MoneyIdr(100000), isTrue);
      expect(b <= const MoneyIdr(50000), isTrue);
      expect(MoneyIdr.zero.isZero, isTrue);
      expect(a.isPositive, isTrue);
      expect((-b).isNegative, isTrue);
      expect(a.toString(), 'Rp 100.000');
    });
  });

  group('IdrFormatter', () {
    test('formats positive, zero, and negative amounts with dot separators', () {
      expect(IdrFormatter.format(163836), 'Rp 163.836');
      expect(IdrFormatter.format(-16400), '-Rp 16.400');
      expect(IdrFormatter.format(0), 'Rp 0');
      expect(IdrFormatter.format(0, showPlusSign: true), '+Rp 0');
      expect(IdrFormatter.format(25, showPlusSign: true), '+Rp 25');
      expect(IdrFormatter.format(-25, showPlusSign: true), '-Rp 25');
      expect(IdrFormatter.format(1500000), 'Rp 1.500.000');
      expect(IdrFormatter.format(999), 'Rp 999');
      expect(IdrFormatter.format(1000), 'Rp 1.000');
      expect(IdrFormatter.format(163836).contains(r'$'), isFalse);
    });
  });

  group('IdrRounding', () {
    test('applyBasisPoints uses Banker rounding half-to-even on ties', () {
      expect(IdrRounding.applyBasisPoints(200, 25), 0);
      expect(IdrRounding.applyBasisPoints(600, 25), 2);
      expect(IdrRounding.applyBasisPoints(1000, 25), 2);
      expect(IdrRounding.applyBasisPoints(100, 150), 2);
      expect(IdrRounding.applyBasisPoints(100000, 1100), 11000);
      expect(IdrRounding.applyBasisPoints(1005, 1100), 111);
      expect(IdrRounding.applyBasisPoints(-600, 25), -2);
    });

    test('roundToNearest50HalfEven enforces half-to-even ties', () {
      expect(IdrRounding.roundToNearest50HalfEven(25), 0);
      expect(IdrRounding.roundToNearest50HalfEven(75), 100);
      expect(IdrRounding.roundToNearest50HalfEven(125), 100);
      expect(IdrRounding.roundToNearest50HalfEven(175), 200);
      expect(IdrRounding.cashRoundingDelta(24), -24);
      expect(IdrRounding.cashRoundingDelta(25), -25);
      expect(IdrRounding.cashRoundingDelta(26), 24);
      expect(IdrRounding.cashRoundingDelta(163836), 14);
    });

    test('Hare-Niemeyer allocator conserves total across equal/weighted', () {
      expect(IdrRounding.allocateEqually(100000, 3), <int>[33334, 33333, 33333]);
      expect(IdrRounding.allocateByWeights(1000, <int>[1, 2, 1]), <int>[250, 500, 250]);
      final weighted = IdrRounding.allocateByWeights(1000, <int>[1, 1, 1]);
      expect(weighted.fold<int>(0, (int acc, int v) => acc + v), 1000);
    });
  });

  group('OrderPricingCalculator', () {
    test('computes member10 + PPN 11% with optional Rp 50 cash rounding', () {
      final nonCash = OrderPricingCalculator.calculate(
        subtotalMinor: 164000,
        discountMode: DiscountMode.member10,
        hasCashTender: false,
        mdrBasisPoints: PosInvariants.edcCardMdrBasisPoints,
      );

      expect(nonCash.discountMinor, 16400);
      expect(nonCash.netTaxableMinor, 147600);
      expect(nonCash.taxMinor, 16236);
      expect(nonCash.preRoundingTotalMinor, 163836);
      expect(nonCash.cashRoundingMinor, 0);
      expect(nonCash.totalMinor, 163836);
      expect(nonCash.mdrMinor, 2458);

      final cash = OrderPricingCalculator.calculate(
        subtotalMinor: 164000,
        discountMode: DiscountMode.member10,
        hasCashTender: true,
      );
      expect(cash.cashRoundingMinor, 14);
      expect(cash.totalMinor, 163850);
      expect(cash.mdrMinor, 0);
    });
  });

  group('PosInvariants', () {
    test('matches canonical ADR-0003 and ADR-0004 values', () {
      expect(PosInvariants.ppnTaxBasisPoints, 1100);
      expect(PosInvariants.memberDiscountBasisPoints, 1000);
      expect(PosInvariants.offlineMaxQueuedCount, 10);
      expect(PosInvariants.offlineMaxSingleTicketMinor, 500000);
      expect(PosInvariants.offlineMaxCumulativeExposureMinor, 2000000);
      expect(PosInvariants.offlineQueueTtlMs, 14400000);
      expect(PosInvariants.offlineMaxCardAttemptsPerHour, 2);
      expect(PosInvariants.chargeVelocityMaxAttempts, 3);
      expect(PosInvariants.chargeVelocityWindowMs, 60000);
      expect(PosInvariants.refundVelocityMaxAttempts, 2);
      expect(PosInvariants.refundVelocityWindowMs, 3600000);
      expect(PosInvariants.pinShortCooldownMs, 30000);
      expect(PosInvariants.pinLongLockoutMs, 300000);
      expect(PosInvariants.pinHardLockdownThreshold, 8);
      expect(PosInvariants.qrisTtlMs, 300000);
      expect(PosInvariants.qrisLateWebhookGraceMs, 60000);
      expect(PosInvariants.bootRecoveryBypassUnlockMs, 15000);
      expect(PosInvariants.singleFlightDebounceMs, 750);
    });
  });
}
