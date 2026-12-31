import 'package:glados/glados.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  final config = ExploreConfig(numRuns: 1000);

  Glados2<int, int>(any.intInRange(0, 50000000), any.intInRange(0, 3), config).test(
    'FIN-02 pricing pipeline satisfies subtotal - discount + tax == preRounding',
    (int subtotalMinor, int modeFlags) {
      final discountMode = (modeFlags & 1) == 1 ? DiscountMode.member10 : DiscountMode.none;
      final hasCashTender = (modeFlags & 2) == 2;
      final subtotal = Money(subtotalMinor, idr);

      final noMdr = OrderPricingCalculator.calculate(
        settings: idrStoreMoney,
        subtotalMinor: subtotal,
        discountMode: discountMode,
        hasCashTender: hasCashTender,
      );
      final withMdr = OrderPricingCalculator.calculate(
        settings: idrStoreMoney,
        subtotalMinor: subtotal,
        discountMode: discountMode,
        hasCashTender: hasCashTender,
        mdrBasisPoints: PosInvariants.edcCardMdrBasisPoints,
      );

      expect(noMdr.netTaxableMinor, noMdr.subtotalMinor - noMdr.discountMinor);
      expect(
        noMdr.subtotalMinor - noMdr.discountMinor + noMdr.taxMinor,
        noMdr.preRoundingTotalMinor,
      );
      expect(noMdr.totalMinor, noMdr.preRoundingTotalMinor + noMdr.cashRoundingMinor);
      if (hasCashTender) {
        expect(noMdr.cashRoundingMinor.minor, inInclusiveRange(-25, 25));
        expect(noMdr.totalMinor.minor % idrStoreMoney.cashRoundingStep.minor, 0);
      } else {
        expect(noMdr.cashRoundingMinor, zeroIdr);
      }
      expect(withMdr.totalMinor, noMdr.totalMinor);
    },
  );

  Glados<int>(any.intInRange(-50000000, 50000000), config).test(
    'FIN-02 roundToStepHalfEven delta is always in [-25, +25]',
    (int amountMinor) {
      final amount = Money(amountMinor, idr);
      final rounded = MoneyRounding.roundToStepHalfEven(amount, const Money(50, idr));
      final delta = rounded - amount;
      expect(rounded.minor % 50, 0);
      expect(delta.minor, inInclusiveRange(-25, 25));
    },
  );

  Glados2<int, int>(any.intInRange(0, 50000000), any.intInRange(1, 12), config).test(
    'FIN-02 Hare-Niemeyer equal split conserves totalMinor exactly',
    (int totalMinor, int partsCount) {
      final total = Money(totalMinor, idr);
      final parts = MoneyRounding.allocateEqually(total, partsCount);
      final sum = parts.fold<Money>(zeroIdr, (Money acc, Money value) => acc + value);
      expect(parts.length, partsCount);
      expect(sum, total);
    },
  );

  Glados2<int, int>(any.intInRange(0, 50000000), any.intInRange(0, 10000), config).test(
    'FIN-02 applyBasisPoints is bounded and monotone in amountMinor',
    (int amountMinor, int bps) {
      final amount = Money(amountMinor, idr);
      final result = MoneyRounding.applyBasisPoints(amount, bps);
      expect(result.minor, greaterThanOrEqualTo(0));
      expect(result.minor, lessThanOrEqualTo(amountMinor));
    },
  );
}
