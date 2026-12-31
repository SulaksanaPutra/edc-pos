import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/checkout_cart_line.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';

final class CheckoutCartSnapshot extends Equatable {
  const CheckoutCartSnapshot({
    required this.pricing,
    this.items = const <CheckoutCartLine>[],
    this.discountMode = DiscountMode.none,
    this.mdrBasisPoints = 0,
  });

  final List<CheckoutCartLine> items;
  final DiscountMode discountMode;
  final OrderPricingBreakdown pricing;
  final int mdrBasisPoints;

  @override
  List<Object?> get props => <Object?>[items, discountMode, pricing, mdrBasisPoints];
}
