import 'package:aegistill_mpos/domain/financial/discount_mode.dart';
import 'package:meta/meta.dart';

/// Immutable breakdown of an order calculated in integer IDR minor units.
@immutable
final class OrderPricingBreakdown {
  const OrderPricingBreakdown({
    required this.subtotalMinor,
    required this.discountMode,
    required this.discountMinor,
    required this.netTaxableMinor,
    required this.taxMinor,
    required this.preRoundingTotalMinor,
    required this.cashRoundingMinor,
    required this.totalMinor,
    required this.mdrMinor,
    required this.hasCashTender,
  });

  final int subtotalMinor;
  final DiscountMode discountMode;
  final int discountMinor;
  final int netTaxableMinor;
  final int taxMinor;
  final int preRoundingTotalMinor;
  final int cashRoundingMinor;
  final int totalMinor;

  /// Internal merchant MDR estimate; never added to [totalMinor].
  final int mdrMinor;
  final bool hasCashTender;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is OrderPricingBreakdown &&
        other.subtotalMinor == subtotalMinor &&
        other.discountMode == discountMode &&
        other.discountMinor == discountMinor &&
        other.netTaxableMinor == netTaxableMinor &&
        other.taxMinor == taxMinor &&
        other.preRoundingTotalMinor == preRoundingTotalMinor &&
        other.cashRoundingMinor == cashRoundingMinor &&
        other.totalMinor == totalMinor &&
        other.mdrMinor == mdrMinor &&
        other.hasCashTender == hasCashTender;
  }

  @override
  int get hashCode => Object.hash(
    subtotalMinor,
    discountMode,
    discountMinor,
    netTaxableMinor,
    taxMinor,
    preRoundingTotalMinor,
    cashRoundingMinor,
    totalMinor,
    mdrMinor,
    hasCashTender,
  );

  @override
  String toString() {
    return 'OrderPricingBreakdown('
        'subtotalMinor: $subtotalMinor, '
        'discountMode: $discountMode, '
        'discountMinor: $discountMinor, '
        'netTaxableMinor: $netTaxableMinor, '
        'taxMinor: $taxMinor, '
        'preRoundingTotalMinor: $preRoundingTotalMinor, '
        'cashRoundingMinor: $cashRoundingMinor, '
        'totalMinor: $totalMinor, '
        'mdrMinor: $mdrMinor, '
        'hasCashTender: $hasCashTender)';
  }
}
