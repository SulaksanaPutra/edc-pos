import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/checkout_cart_line.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';

const OrderPricingBreakdown kEmptyCheckoutPricing = OrderPricingBreakdown(
  subtotalMinor: Money.zero,
  discountMode: DiscountMode.none,
  discountMinor: Money.zero,
  netTaxableMinor: Money.zero,
  taxMinor: Money.zero,
  preRoundingTotalMinor: Money.zero,
  cashRoundingMinor: Money.zero,
  totalMinor: Money.zero,
  mdrMinor: Money.zero,
  hasCashTender: false,
);

final class CheckoutCartSnapshot extends Equatable {
  const CheckoutCartSnapshot({
    this.items = const <CheckoutCartLine>[],
    this.discountMode = DiscountMode.none,
    this.pricing = kEmptyCheckoutPricing,
    this.mdrBasisPoints = 0,
  });

  final List<CheckoutCartLine> items;
  final DiscountMode discountMode;
  final OrderPricingBreakdown pricing;
  final int mdrBasisPoints;

  @override
  List<Object?> get props => <Object?>[items, discountMode, pricing, mdrBasisPoints];
}
