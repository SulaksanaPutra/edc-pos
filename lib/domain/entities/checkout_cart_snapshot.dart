import 'package:aegistill_mpos/domain/entities/checkout_cart_line.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_breakdown.dart';
import 'package:equatable/equatable.dart';

const OrderPricingBreakdown kEmptyCheckoutPricing = OrderPricingBreakdown(
  subtotalMinor: 0,
  discountMode: DiscountMode.none,
  discountMinor: 0,
  netTaxableMinor: 0,
  taxMinor: 0,
  preRoundingTotalMinor: 0,
  cashRoundingMinor: 0,
  totalMinor: 0,
  mdrMinor: 0,
  hasCashTender: false,
);

/// Pure domain snapshot of cart items and pricing for payment execution.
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
