import 'package:aegistill_mpos/domain/financial/discount_mode.dart';
import 'package:aegistill_mpos/domain/financial/idr_rounding.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_breakdown.dart';
import 'package:aegistill_mpos/domain/financial/pos_invariants.dart';

/// Pure-Dart integer IDR order pricing pipeline calculator (ADR-0003).
abstract final class OrderPricingCalculator {
  /// Computes order totals:
  /// `subtotalMinor -> discountMinor -> netTaxableMinor -> PPN 11% taxMinor`
  /// `-> optional Rp 50 cashRoundingMinor -> totalMinor`.
  ///
  /// [mdrBasisPoints] computes internal merchant MDR expense and is never
  /// added to the customer [OrderPricingBreakdown.totalMinor].
  static OrderPricingBreakdown calculate({
    required int subtotalMinor,
    required DiscountMode discountMode,
    required bool hasCashTender,
    int mdrBasisPoints = 0,
  }) {
    if (subtotalMinor < 0) {
      throw ArgumentError.value(subtotalMinor, 'subtotalMinor', 'must be non-negative');
    }
    if (mdrBasisPoints < 0) {
      throw ArgumentError.value(mdrBasisPoints, 'mdrBasisPoints', 'must be non-negative');
    }

    final discountMinor = switch (discountMode) {
      DiscountMode.none => 0,
      DiscountMode.member10 => IdrRounding.applyBasisPoints(
        subtotalMinor,
        PosInvariants.memberDiscountBasisPoints,
      ),
    };

    final netTaxableMinor = subtotalMinor - discountMinor;
    final taxMinor = IdrRounding.applyBasisPoints(netTaxableMinor, PosInvariants.ppnTaxBasisPoints);
    final preRoundingTotalMinor = netTaxableMinor + taxMinor;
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
    );
  }
}
