import 'package:meta/meta.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/value_objects/money.dart';

@immutable
final class OrderPricingBreakdown {
  const OrderPricingBreakdown({
    required this.subtotalMinor,
    required this.discountMode,
    required this.discountMinor,
    required this.netTaxableMinor,
    required this.tax,
    required this.taxMinor,
    required this.preRoundingTotalMinor,
    required this.cashRoundingMinor,
    required this.totalMinor,
    required this.mdrMinor,
    required this.hasCashTender,
    required this.depositPaidMinor,
  });

  OrderPricingBreakdown.empty(StoreMoneySettings settings)
    : subtotalMinor = Money.zero(settings.currency),
      discountMode = DiscountMode.none,
      discountMinor = Money.zero(settings.currency),
      netTaxableMinor = Money.zero(settings.currency),
      tax = settings.tax,
      taxMinor = Money.zero(settings.currency),
      preRoundingTotalMinor = Money.zero(settings.currency),
      cashRoundingMinor = Money.zero(settings.currency),
      totalMinor = Money.zero(settings.currency),
      mdrMinor = Money.zero(settings.currency),
      hasCashTender = false,
      depositPaidMinor = Money.zero(settings.currency);

  final Money subtotalMinor;
  final DiscountMode discountMode;
  final Money discountMinor;
  final Money netTaxableMinor;
  final TaxRule tax;
  final Money taxMinor;
  final Money preRoundingTotalMinor;
  final Money cashRoundingMinor;
  final Money totalMinor;

  final Money mdrMinor;
  final bool hasCashTender;
  final Money depositPaidMinor;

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
        other.tax == tax &&
        other.taxMinor == taxMinor &&
        other.preRoundingTotalMinor == preRoundingTotalMinor &&
        other.cashRoundingMinor == cashRoundingMinor &&
        other.totalMinor == totalMinor &&
        other.mdrMinor == mdrMinor &&
        other.hasCashTender == hasCashTender &&
        other.depositPaidMinor == depositPaidMinor;
  }

  @override
  int get hashCode => Object.hash(
    subtotalMinor,
    discountMode,
    discountMinor,
    netTaxableMinor,
    tax,
    taxMinor,
    preRoundingTotalMinor,
    cashRoundingMinor,
    totalMinor,
    mdrMinor,
    hasCashTender,
    depositPaidMinor,
  );

  @override
  String toString() {
    return 'OrderPricingBreakdown('
        'subtotalMinor: $subtotalMinor, '
        'discountMode: $discountMode, '
        'discountMinor: $discountMinor, '
        'netTaxableMinor: $netTaxableMinor, '
        'tax: $tax, '
        'taxMinor: $taxMinor, '
        'preRoundingTotalMinor: $preRoundingTotalMinor, '
        'cashRoundingMinor: $cashRoundingMinor, '
        'totalMinor: $totalMinor, '
        'mdrMinor: $mdrMinor, '
        'hasCashTender: $hasCashTender, '
        'depositPaidMinor: $depositPaidMinor)';
  }
}
