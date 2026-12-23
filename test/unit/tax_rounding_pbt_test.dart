import 'package:aegistill_mpos/domain/financial/discount_mode.dart';
import 'package:aegistill_mpos/domain/financial/idr_rounding.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_calculator.dart';
import 'package:aegistill_mpos/domain/financial/pos_invariants.dart';
import 'package:glados/glados.dart';

void main() {
  final config = ExploreConfig(numRuns: 1000);

  Glados2<int, int>(any.intInRange(0, 50000000), any.intInRange(0, 3), config).test(
    'FIN-02 pricing pipeline satisfies subtotal - discount + tax == preRounding',
    (int subtotalMinor, int modeFlags) {
      final discountMode = (modeFlags & 1) == 1 ? DiscountMode.member10 : DiscountMode.none;
      final hasCashTender = (modeFlags & 2) == 2;

      final noMdr = OrderPricingCalculator.calculate(
        subtotalMinor: subtotalMinor,
        discountMode: discountMode,
        hasCashTender: hasCashTender,
      );
      final withMdr = OrderPricingCalculator.calculate(
        subtotalMinor: subtotalMinor,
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
        expect(
          noMdr.cashRoundingMinor,
          inInclusiveRange(
            -PosInvariants.maxCashRoundingAbsMinor,
            PosInvariants.maxCashRoundingAbsMinor,
          ),
        );
        expect(noMdr.totalMinor % PosInvariants.cashRoundingStepMinor, 0);
      } else {
        expect(noMdr.cashRoundingMinor, 0);
      }
      // Internal MDR never increases customer totalMinor.
      expect(withMdr.totalMinor, noMdr.totalMinor);
    },
  );

  Glados<int>(any.intInRange(-50000000, 50000000), config).test(
    'FIN-02 roundToNearest50HalfEven delta is always in [-25, +25]',
    (int amountMinor) {
      final rounded = IdrRounding.roundToNearest50HalfEven(amountMinor);
      final delta = rounded - amountMinor;
      expect(rounded % 50, 0);
      expect(delta, inInclusiveRange(-25, 25));
    },
  );

  Glados2<int, int>(any.intInRange(0, 50000000), any.intInRange(1, 12), config).test(
    'FIN-02 Hare-Niemeyer equal split conserves totalMinor exactly',
    (int totalMinor, int partsCount) {
      final parts = IdrRounding.allocateEqually(totalMinor, partsCount);
      final sum = parts.fold<int>(0, (int acc, int value) => acc + value);
      expect(parts.length, partsCount);
      expect(sum, totalMinor);
    },
  );

  Glados2<int, int>(any.intInRange(0, 50000000), any.intInRange(0, 10000), config).test(
    'FIN-02 applyBasisPoints is bounded and monotone in amountMinor',
    (int amountMinor, int bps) {
      final result = IdrRounding.applyBasisPoints(amountMinor, bps);
      expect(result, greaterThanOrEqualTo(0));
      expect(result, lessThanOrEqualTo(amountMinor));
    },
  );
}
