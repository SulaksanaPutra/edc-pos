import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';

const OrderPricingBreakdown kEmptyCartPricing = OrderPricingBreakdown(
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

final class CartLineItem extends Equatable {
  const CartLineItem({
    required this.id,
    required this.sku,
    required this.name,
    required this.unitPriceMinor,
    required this.quantity,
    this.catalogItemId,
    this.customNote,
  });

  final String id;
  final String? catalogItemId;
  final String sku;
  final String name;
  final int unitPriceMinor;
  final int quantity;
  final String? customNote;

  int get lineTotalMinor => unitPriceMinor * quantity;

  CartLineItem copyWith({int? quantity}) {
    return CartLineItem(
      id: id,
      catalogItemId: catalogItemId,
      sku: sku,
      name: name,
      unitPriceMinor: unitPriceMinor,
      quantity: quantity ?? this.quantity,
      customNote: customNote,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    catalogItemId,
    sku,
    name,
    unitPriceMinor,
    quantity,
    customNote,
  ];
}

final class CartState extends Equatable {
  const CartState({
    this.items = const <CartLineItem>[],
    this.discountMode = DiscountMode.none,
    this.appliedCoupon,
    this.activeBooking,
    this.isApplyingCoupon = false,
    this.couponErrorMessage,
    this.pricing = kEmptyCartPricing,
    this.mdrBasisPoints = 0,
    this.heldOrdersCount = 0,
    this.heldOrders = const <Order>[],
    this.heldOrderItems = const <String, List<OrderLineItem>>{},
    this.lastParkedOrderId,
    this.errorMessage,
  });

  final List<CartLineItem> items;
  final DiscountMode discountMode;
  final AppliedCoupon? appliedCoupon;
  final Booking? activeBooking;
  final bool isApplyingCoupon;
  final Notice? couponErrorMessage;
  final OrderPricingBreakdown pricing;
  final int mdrBasisPoints;
  final int heldOrdersCount;
  final List<Order> heldOrders;
  final Map<String, List<OrderLineItem>> heldOrderItems;
  final String? lastParkedOrderId;
  final String? errorMessage;

  bool get isEmpty => items.isEmpty;
  int get totalQuantity => items.fold<int>(0, (sum, item) => sum + item.quantity);
  int get subtotalMinor => pricing.subtotalMinor.minor;
  int get discountMinor => pricing.discountMinor.minor;
  int get netTaxableMinor => pricing.netTaxableMinor.minor;
  int get taxMinor => pricing.taxMinor.minor;
  int get depositPaidMinor => pricing.depositPaidMinor.minor;
  int get cashRoundingMinor => pricing.cashRoundingMinor.minor;
  int get mdrMinor => pricing.mdrMinor.minor;
  int get totalMinor => pricing.totalMinor.minor;

  CartState copyWith({
    List<CartLineItem>? items,
    DiscountMode? discountMode,
    AppliedCoupon? appliedCoupon,
    bool clearAppliedCoupon = false,
    Booking? activeBooking,
    bool clearActiveBooking = false,
    bool? isApplyingCoupon,
    Notice? couponErrorMessage,
    bool clearCouponErrorMessage = false,
    OrderPricingBreakdown? pricing,
    int? mdrBasisPoints,
    int? heldOrdersCount,
    List<Order>? heldOrders,
    Map<String, List<OrderLineItem>>? heldOrderItems,
    String? lastParkedOrderId,
    bool clearLastParkedOrderId = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return CartState(
      items: items ?? this.items,
      discountMode: discountMode ?? this.discountMode,
      appliedCoupon: clearAppliedCoupon ? null : (appliedCoupon ?? this.appliedCoupon),
      activeBooking: clearActiveBooking ? null : (activeBooking ?? this.activeBooking),
      isApplyingCoupon: isApplyingCoupon ?? this.isApplyingCoupon,
      couponErrorMessage: clearCouponErrorMessage
          ? null
          : (couponErrorMessage ?? this.couponErrorMessage),
      pricing: pricing ?? this.pricing,
      mdrBasisPoints: mdrBasisPoints ?? this.mdrBasisPoints,
      heldOrdersCount: heldOrdersCount ?? this.heldOrdersCount,
      heldOrders: heldOrders ?? this.heldOrders,
      heldOrderItems: heldOrderItems ?? this.heldOrderItems,
      lastParkedOrderId: clearLastParkedOrderId
          ? null
          : (lastParkedOrderId ?? this.lastParkedOrderId),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    items,
    discountMode,
    appliedCoupon,
    activeBooking,
    isApplyingCoupon,
    couponErrorMessage,
    pricing,
    mdrBasisPoints,
    heldOrdersCount,
    heldOrders,
    heldOrderItems,
    lastParkedOrderId,
    errorMessage,
  ];
}
