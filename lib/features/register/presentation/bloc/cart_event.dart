import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/enums/discount_mode.dart';

sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CartStarted extends CartEvent {
  const CartStarted();
}

final class CartItemAdded extends CartEvent {
  const CartItemAdded(this.item);

  final CatalogItem item;

  @override
  List<Object?> get props => <Object?>[item];
}

final class CartCustomItemAdded extends CartEvent {
  const CartCustomItemAdded({
    required this.unitPriceMinor,
    this.name = 'Custom Amount',
    this.customNote,
  });

  final int unitPriceMinor;
  final String name;
  final String? customNote;

  @override
  List<Object?> get props => <Object?>[unitPriceMinor, name, customNote];
}

final class CartItemIncremented extends CartEvent {
  const CartItemIncremented(this.lineItemId);

  final String lineItemId;

  @override
  List<Object?> get props => <Object?>[lineItemId];
}

final class CartItemDecremented extends CartEvent {
  const CartItemDecremented(this.lineItemId);

  final String lineItemId;

  @override
  List<Object?> get props => <Object?>[lineItemId];
}

final class CartItemRemoved extends CartEvent {
  const CartItemRemoved(this.lineItemId);

  final String lineItemId;

  @override
  List<Object?> get props => <Object?>[lineItemId];
}

final class CartDiscountModeChanged extends CartEvent {
  const CartDiscountModeChanged(this.discountMode);

  final DiscountMode discountMode;

  @override
  List<Object?> get props => <Object?>[discountMode];
}

final class CartCouponRedeemed extends CartEvent {
  const CartCouponRedeemed(this.code);

  final String code;

  @override
  List<Object?> get props => <Object?>[code];
}

final class CartCouponRemoved extends CartEvent {
  const CartCouponRemoved();
}

final class CartMdrBasisPointsChanged extends CartEvent {
  const CartMdrBasisPointsChanged(this.mdrBasisPoints);

  final int mdrBasisPoints;

  @override
  List<Object?> get props => <Object?>[mdrBasisPoints];
}

final class CartCleared extends CartEvent {
  const CartCleared();
}

final class CartBookingApplied extends CartEvent {
  const CartBookingApplied(this.booking);

  final Booking booking;

  @override
  List<Object?> get props => <Object?>[booking];
}

final class CartOrderParked extends CartEvent {
  const CartOrderParked({this.note, this.orderNumber});

  final String? note;
  final String? orderNumber;

  @override
  List<Object?> get props => <Object?>[note, orderNumber];
}

final class CartHeldOrderResumed extends CartEvent {
  const CartHeldOrderResumed(this.heldOrderId);

  final String heldOrderId;

  @override
  List<Object?> get props => <Object?>[heldOrderId];
}

final class CartHeldOrderDiscarded extends CartEvent {
  const CartHeldOrderDiscarded(this.heldOrderId);

  final String heldOrderId;

  @override
  List<Object?> get props => <Object?>[heldOrderId];
}

final class CartHeldOrdersCountUpdated extends CartEvent {
  const CartHeldOrdersCountUpdated({
    required this.count,
    required this.heldOrders,
    this.heldOrderItems = const <String, List<OrderLineItem>>{},
  });

  final int count;
  final List<Order> heldOrders;
  final Map<String, List<OrderLineItem>> heldOrderItems;

  @override
  List<Object?> get props => <Object?>[count, heldOrders, heldOrderItems];
}

final class CartMoneySettingsChanged extends CartEvent {
  const CartMoneySettingsChanged(this.settings);

  final StoreMoneySettings settings;

  @override
  List<Object?> get props => <Object?>[settings];
}
