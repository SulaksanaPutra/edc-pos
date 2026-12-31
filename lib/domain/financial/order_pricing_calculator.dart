import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';

abstract final class OrderPricingCalculator {
  static OrderPricingBreakdown calculate({
    required Money subtotalMinor,
    required DiscountMode discountMode,
    required bool hasCashTender,
    required StoreMoneySettings settings,
    int mdrBasisPoints = 0,
    AppliedCoupon? appliedCoupon,
    Money? depositPaidMinor,
  }) {
    if (subtotalMinor.isNegative) {
      throw ArgumentError.value(subtotalMinor, 'subtotalMinor', 'must be non-negative');
    }
    if (mdrBasisPoints < 0) {
      throw ArgumentError.value(mdrBasisPoints, 'mdrBasisPoints', 'must be non-negative');
    }
    final zero = Money.zero(settings.currency);
    final depositMinor = depositPaidMinor ?? zero;
    if (depositMinor.isNegative) {
      throw ArgumentError.value(depositPaidMinor, 'depositPaidMinor', 'must be non-negative');
    }

    final discountMinor = appliedCoupon != null
        ? appliedCoupon.computeDiscountMinor(subtotalMinor)
        : switch (discountMode) {
            DiscountMode.none => zero,
            DiscountMode.member10 => MoneyRounding.applyBasisPoints(
              subtotalMinor,
              PosInvariants.memberDiscountBasisPoints,
            ),
          };

    final netTaxableMinor = subtotalMinor - discountMinor;
    final taxMinor = MoneyRounding.applyBasisPoints(netTaxableMinor, settings.tax.basisPoints);
    final grossTotalMinor = netTaxableMinor + taxMinor;
    final effectiveDepositMinor = depositMinor > grossTotalMinor ? grossTotalMinor : depositMinor;
    final preRoundingTotalMinor = grossTotalMinor - effectiveDepositMinor;
    final cashRoundingMinor = hasCashTender
        ? MoneyRounding.cashRoundingDelta(preRoundingTotalMinor, settings.cashRoundingStep)
        : zero;
    final totalMinor = preRoundingTotalMinor + cashRoundingMinor;
    final mdrMinor = mdrBasisPoints > 0
        ? MoneyRounding.applyBasisPoints(preRoundingTotalMinor, mdrBasisPoints)
        : zero;

    return OrderPricingBreakdown(
      subtotalMinor: subtotalMinor,
      discountMode: discountMode,
      discountMinor: discountMinor,
      netTaxableMinor: netTaxableMinor,
      tax: settings.tax,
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
