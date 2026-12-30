import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/idr_formatter.dart';
import 'package:pos/domain/financial/idr_rounding.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/domain/value_objects/money.dart';

void main() {
  group('Money', () {
    test('supports integer arithmetic, comparisons, and equality', () {
      const a = Money(100000);
      const b = Money(50000);

      expect(a + b, const Money(150000));
      expect(a - b, const Money(50000));
      expect(-b, const Money(-50000));
      expect((-b).abs(), b);
      expect(b * 3, const Money(150000));
      expect(a > b, isTrue);
      expect(b < a, isTrue);
      expect(a >= const Money(100000), isTrue);
      expect(b <= const Money(50000), isTrue);
      expect(Money.zero.isZero, isTrue);
      expect(a.isPositive, isTrue);
      expect((-b).isNegative, isTrue);
      expect(a.toString(), 'Rp 100.000');
    });

    test('supports multi-currency codes and rejects mixed-currency operations', () {
      const eurA = Money(5000, currencyCode: 'EUR');
      const eurB = Money(2500, currencyCode: 'EUR');
      const idr = Money(5000);

      expect(eurA + eurB, const Money(7500, currencyCode: 'EUR'));
      expect(eurA == idr, isFalse);
      expect(eurA.format(), 'EUR 5000');
      expect(() => eurA + idr, throwsArgumentError);
      expect(() => eurA - idr, throwsArgumentError);
      expect(() => eurA < idr, throwsArgumentError);
      expect(() => eurA.compareTo(idr), throwsArgumentError);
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
      expect(IdrRounding.applyBasisPoints(const Money(200), 25), Money.zero);
      expect(IdrRounding.applyBasisPoints(const Money(600), 25), const Money(2));
      expect(IdrRounding.applyBasisPoints(const Money(1000), 25), const Money(2));
      expect(IdrRounding.applyBasisPoints(const Money(100), 150), const Money(2));
      expect(IdrRounding.applyBasisPoints(const Money(100000), 1100), const Money(11000));
      expect(IdrRounding.applyBasisPoints(const Money(1005), 1100), const Money(111));
      expect(IdrRounding.applyBasisPoints(const Money(-600), 25), const Money(-2));
    });

    test('roundToNearest50HalfEven enforces half-to-even ties', () {
      expect(IdrRounding.roundToNearest50HalfEven(const Money(25)), Money.zero);
      expect(IdrRounding.roundToNearest50HalfEven(const Money(75)), const Money(100));
      expect(IdrRounding.roundToNearest50HalfEven(const Money(125)), const Money(100));
      expect(IdrRounding.roundToNearest50HalfEven(const Money(175)), const Money(200));
      expect(IdrRounding.cashRoundingDelta(const Money(24)), const Money(-24));
      expect(IdrRounding.cashRoundingDelta(const Money(25)), const Money(-25));
      expect(IdrRounding.cashRoundingDelta(const Money(26)), const Money(24));
      expect(IdrRounding.cashRoundingDelta(const Money(163836)), const Money(14));
    });

    test('Hare-Niemeyer allocator conserves total across equal/weighted', () {
      expect(IdrRounding.allocateEqually(const Money(100000), 3), const <Money>[
        Money(33334),
        Money(33333),
        Money(33333),
      ]);
      expect(IdrRounding.allocateByWeights(const Money(1000), <int>[1, 2, 1]), const <Money>[
        Money(250),
        Money(500),
        Money(250),
      ]);
      final weighted = IdrRounding.allocateByWeights(const Money(1000), <int>[1, 1, 1]);
      expect(weighted.fold<Money>(Money.zero, (Money acc, Money v) => acc + v), const Money(1000));
    });
  });

  group('OrderPricingCalculator', () {
    test('computes member10 + PPN 11% with optional Rp 50 cash rounding', () {
      final nonCash = OrderPricingCalculator.calculate(
        subtotalMinor: const Money(164000),
        discountMode: DiscountMode.member10,
        hasCashTender: false,
        mdrBasisPoints: PosInvariants.edcCardMdrBasisPoints,
      );

      expect(nonCash.discountMinor, const Money(16400));
      expect(nonCash.netTaxableMinor, const Money(147600));
      expect(nonCash.taxMinor, const Money(16236));
      expect(nonCash.preRoundingTotalMinor, const Money(163836));
      expect(nonCash.cashRoundingMinor, Money.zero);
      expect(nonCash.totalMinor, const Money(163836));
      expect(nonCash.mdrMinor, const Money(2458));

      final cash = OrderPricingCalculator.calculate(
        subtotalMinor: const Money(164000),
        discountMode: DiscountMode.member10,
        hasCashTender: true,
      );
      expect(cash.cashRoundingMinor, const Money(14));
      expect(cash.totalMinor, const Money(163850));
      expect(cash.mdrMinor, Money.zero);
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
