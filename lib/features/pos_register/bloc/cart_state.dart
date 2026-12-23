import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/financial/discount_mode.dart' as fin;
import 'package:aegistill_mpos/domain/financial/order_pricing_breakdown.dart';
import 'package:equatable/equatable.dart';

const OrderPricingBreakdown kEmptyCartPricing = OrderPricingBreakdown(
  subtotalMinor: 0,
  discountMode: fin.DiscountMode.none,
  discountMinor: 0,
  netTaxableMinor: 0,
  taxMinor: 0,
  preRoundingTotalMinor: 0,
  cashRoundingMinor: 0,
  totalMinor: 0,
  mdrMinor: 0,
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
    this.pricing = kEmptyCartPricing,
    this.mdrBasisPoints = 0,
    this.heldOrdersCount = 0,
    this.heldOrders = const <Order>[],
    this.lastParkedOrderId,
    this.errorMessage,
  });

  final List<CartLineItem> items;
  final DiscountMode discountMode;
  final OrderPricingBreakdown pricing;
  final int mdrBasisPoints;
  final int heldOrdersCount;
  final List<Order> heldOrders;
  final String? lastParkedOrderId;
  final String? errorMessage;

  bool get isEmpty => items.isEmpty;
  int get totalQuantity => items.fold<int>(0, (sum, item) => sum + item.quantity);
  int get subtotalMinor => pricing.subtotalMinor;
  int get discountMinor => pricing.discountMinor;
  int get netTaxableMinor => pricing.netTaxableMinor;
  int get taxMinor => pricing.taxMinor;
  int get cashRoundingMinor => pricing.cashRoundingMinor;
  int get mdrMinor => pricing.mdrMinor;
  int get totalMinor => pricing.totalMinor;

  CartState copyWith({
    List<CartLineItem>? items,
    DiscountMode? discountMode,
    OrderPricingBreakdown? pricing,
    int? mdrBasisPoints,
    int? heldOrdersCount,
    List<Order>? heldOrders,
    String? lastParkedOrderId,
    bool clearLastParkedOrderId = false,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return CartState(
      items: items ?? this.items,
      discountMode: discountMode ?? this.discountMode,
      pricing: pricing ?? this.pricing,
      mdrBasisPoints: mdrBasisPoints ?? this.mdrBasisPoints,
      heldOrdersCount: heldOrdersCount ?? this.heldOrdersCount,
      heldOrders: heldOrders ?? this.heldOrders,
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
    pricing,
    mdrBasisPoints,
    heldOrdersCount,
    heldOrders,
    lastParkedOrderId,
    errorMessage,
  ];
}
