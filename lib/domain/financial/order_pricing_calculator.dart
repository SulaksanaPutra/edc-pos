import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/idr_rounding.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';

abstract final class OrderPricingCalculator {
  static OrderPricingBreakdown calculate({
    required int subtotalMinor,
    required DiscountMode discountMode,
    required bool hasCashTender,
    int mdrBasisPoints = 0,
    AppliedCoupon? appliedCoupon,
    int depositPaidMinor = 0,
  }) {
    if (subtotalMinor < 0) {
      throw ArgumentError.value(subtotalMinor, 'subtotalMinor', 'must be non-negative');
    }
    if (mdrBasisPoints < 0) {
      throw ArgumentError.value(mdrBasisPoints, 'mdrBasisPoints', 'must be non-negative');
    }
    if (depositPaidMinor < 0) {
      throw ArgumentError.value(depositPaidMinor, 'depositPaidMinor', 'must be non-negative');
    }

    final discountMinor = appliedCoupon != null
        ? appliedCoupon.computeDiscountMinor(subtotalMinor)
        : switch (discountMode) {
            DiscountMode.none => 0,
            DiscountMode.member10 => IdrRounding.applyBasisPoints(
              subtotalMinor,
              PosInvariants.memberDiscountBasisPoints,
            ),
          };

    final netTaxableMinor = subtotalMinor - discountMinor;
    final taxMinor = IdrRounding.applyBasisPoints(netTaxableMinor, PosInvariants.ppnTaxBasisPoints);
    final grossTotalMinor = netTaxableMinor + taxMinor;
    final effectiveDepositMinor = depositPaidMinor > grossTotalMinor
        ? grossTotalMinor
        : depositPaidMinor;
    final preRoundingTotalMinor = grossTotalMinor - effectiveDepositMinor;
    final cashRoundingMinor = hasCashTender
        ? IdrRounding.cashRoundingDelta(preRoundingTotalMinor)
        : 0;
    final totalMinor = preRoundingTotalMinor + cashRoundingMinor;
    final mdrMinor = mdrBasisPoints > 0
        ? IdrRounding.applyBasisPoints(preRoundingTotalMinor, mdrBasisPoints)
        : 0;

    return OrderPricingBreakdown(
      subtotalMinor: subtotalMinor,
      discountMode: discountMode,
      discountMinor: discountMinor,
      netTaxableMinor: netTaxableMinor,
      taxMinor: taxMinor,
      preRoundingTotalMinor: preRoundingTotalMinor,
      cashRoundingMinor: cashRoundingMinor,
      totalMinor: totalMinor,
      mdrMinor: mdrMinor,
      hasCashTender: hasCashTender,
      depositPaidMinor: effectiveDepositMinor,
    );
  }
}
