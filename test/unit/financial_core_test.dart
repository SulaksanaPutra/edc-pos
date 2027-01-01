import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/money_formatter.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('Money', () {
    test('supports integer arithmetic, comparisons, and equality', () {
      const a = Money(100000, idr);
      const b = Money(50000, idr);

      expect(a + b, const Money(150000, idr));
      expect(a - b, const Money(50000, idr));
      expect(-b, const Money(-50000, idr));
      expect((-b).abs(), b);
      expect(b * 3, const Money(150000, idr));
      expect(a > b, isTrue);
      expect(b < a, isTrue);
      expect(a >= const Money(100000, idr), isTrue);
      expect(b <= const Money(50000, idr), isTrue);
      expect(zeroIdr.isZero, isTrue);
      expect(a.isPositive, isTrue);
      expect((-b).isNegative, isTrue);
      expect(a.toString(), 'Rp 100.000');
    });

    test('rejects mixing currencies', () {
      const dollars = Money(5000, usd);
      const rupiah = Money(5000, idr);

      expect(dollars + const Money(2500, usd), const Money(7500, usd));
      expect(dollars == rupiah, isFalse);
      expect(() => dollars + rupiah, throwsArgumentError);
      expect(() => dollars - rupiah, throwsArgumentError);
      expect(() => dollars < rupiah, throwsArgumentError);
      expect(() => dollars.compareTo(rupiah), throwsArgumentError);
    });
  });

  group('MoneyFormatter', () {
    for (final (minor, currency, expected) in <(int, Currency, String)>[
      (163836, idr, 'Rp 163.836'),
      (-16400, idr, '-Rp 16.400'),
      (0, idr, 'Rp 0'),
      (1500000, idr, 'Rp 1.500.000'),
      (0, usd, r'$0.00'),
      (5, usd, r'$0.05'),
      (400, usd, r'$4.00'),
      (-123456789, usd, r'-$1,234,567.89'),
      (1980, jpy, '¥1,980'),
    ]) {
      test('formats $minor ${currency.code} as $expected', () {
        expect(MoneyFormatter.format(minor, currency), expected);
        expect(Money(minor, currency).format(), expected);
      });
    }

    test('adds a plus sign on request', () {
      expect(MoneyFormatter.format(25, idr, showPlusSign: true), '+Rp 25');
      expect(MoneyFormatter.format(-25, idr, showPlusSign: true), '-Rp 25');
      expect(MoneyFormatter.format(25, usd, showPlusSign: true), r'+$0.25');
    });
  });

  group('MoneyRounding', () {
    test('applyBasisPoints uses Banker rounding half-to-even on ties', () {
      expect(MoneyRounding.applyBasisPoints(const Money(200, idr), 25), zeroIdr);
      expect(MoneyRounding.applyBasisPoints(const Money(600, idr), 25), const Money(2, idr));
      expect(MoneyRounding.applyBasisPoints(const Money(1000, idr), 25), const Money(2, idr));
      expect(MoneyRounding.applyBasisPoints(const Money(100, idr), 150), const Money(2, idr));
      expect(
        MoneyRounding.applyBasisPoints(const Money(100000, idr), 1100),
        const Money(11000, idr),
      );
      expect(MoneyRounding.applyBasisPoints(const Money(1005, idr), 1100), const Money(111, idr));
      expect(MoneyRounding.applyBasisPoints(const Money(-600, idr), 25), const Money(-2, idr));
    });

    test('roundToStepHalfEven enforces half-to-even ties', () {
      expect(
        MoneyRounding.roundToStepHalfEven(const Money(25, idr), const Money(50, idr)),
        zeroIdr,
      );
      expect(
        MoneyRounding.roundToStepHalfEven(const Money(75, idr), const Money(50, idr)),
        const Money(100, idr),
      );
      expect(
        MoneyRounding.roundToStepHalfEven(const Money(125, idr), const Money(50, idr)),
        const Money(100, idr),
      );
      expect(
        MoneyRounding.roundToStepHalfEven(const Money(175, idr), const Money(50, idr)),
        const Money(200, idr),
      );
      expect(
        MoneyRounding.cashRoundingDelta(const Money(24, idr), const Money(50, idr)),
        const Money(-24, idr),
      );
      expect(
        MoneyRounding.cashRoundingDelta(const Money(25, idr), const Money(50, idr)),
        const Money(-25, idr),
      );
      expect(
        MoneyRounding.cashRoundingDelta(const Money(26, idr), const Money(50, idr)),
        const Money(24, idr),
      );
      expect(
        MoneyRounding.cashRoundingDelta(const Money(163836, idr), const Money(50, idr)),
        const Money(14, idr),
      );
    });

    test('rounds to the step of each currency', () {
      const step = Money(5, usd);
      expect(
        MoneyRounding.roundToStepHalfEven(const Money(1082, usd), step),
        const Money(1080, usd),
      );
      expect(
        MoneyRounding.roundToStepHalfEven(const Money(1083, usd), step),
        const Money(1085, usd),
      );
      expect(MoneyRounding.cashRoundingDelta(const Money(1083, jpy), const Money(1, jpy)).minor, 0);
    });

    test('Hare-Niemeyer allocator conserves total across equal/weighted', () {
      expect(MoneyRounding.allocateEqually(const Money(100000, idr), 3), const <Money>[
        Money(33334, idr),
        Money(33333, idr),
        Money(33333, idr),
      ]);
      expect(MoneyRounding.allocateByWeights(const Money(1000, idr), <int>[1, 2, 1]), const <Money>[
        Money(250, idr),
        Money(500, idr),
        Money(250, idr),
      ]);
      final weighted = MoneyRounding.allocateByWeights(const Money(1000, idr), <int>[1, 1, 1]);
      expect(
        weighted.fold<Money>(zeroIdr, (Money acc, Money v) => acc + v),
        const Money(1000, idr),
      );
    });
  });

  group('OrderPricingCalculator', () {
    test('computes member10 + VAT 11% with optional Rp 50 cash rounding', () {
      final nonCash = OrderPricingCalculator.calculate(
        settings: idrStoreMoney,
        subtotalMinor: const Money(164000, idr),
        discountMode: DiscountMode.member10,
        hasCashTender: false,
        mdrBasisPoints: PosInvariants.edcCardMdrBasisPoints,
      );

      expect(nonCash.discountMinor, const Money(16400, idr));
      expect(nonCash.netTaxableMinor, const Money(147600, idr));
      expect(nonCash.taxMinor, const Money(16236, idr));
      expect(nonCash.preRoundingTotalMinor, const Money(163836, idr));
      expect(nonCash.cashRoundingMinor, zeroIdr);
      expect(nonCash.totalMinor, const Money(163836, idr));
      expect(nonCash.mdrMinor, const Money(2458, idr));

      final cash = OrderPricingCalculator.calculate(
        settings: idrStoreMoney,
        subtotalMinor: const Money(164000, idr),
        discountMode: DiscountMode.member10,
        hasCashTender: true,
      );
      expect(cash.cashRoundingMinor, const Money(14, idr));
      expect(cash.totalMinor, const Money(163850, idr));
      expect(cash.mdrMinor, zeroIdr);
    });

    test('uses the tax and rounding of the store', () {
      final dollars = OrderPricingCalculator.calculate(
        settings: usdStoreMoney,
        subtotalMinor: const Money(1000, usd),
        discountMode: DiscountMode.none,
        hasCashTender: true,
      );
      expect(dollars.tax, usdStoreMoney.tax);
      expect(dollars.taxMinor, const Money(82, usd));
      expect(dollars.cashRoundingMinor, const Money(-2, usd));
      expect(dollars.totalMinor, const Money(1080, usd));

      final yen = OrderPricingCalculator.calculate(
        settings: jpyStoreMoney,
        subtotalMinor: const Money(1000, jpy),
        discountMode: DiscountMode.none,
        hasCashTender: true,
      );
      expect(yen.taxMinor, const Money(100, jpy));
      expect(yen.totalMinor, const Money(1100, jpy));
    });
  });

  group('PosInvariants', () {
    test('matches canonical ADR-0003 and ADR-0004 values', () {
      expect(PosInvariants.memberDiscountBasisPoints, 1000);
      expect(PosInvariants.offlineMaxQueuedCount, 10);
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
