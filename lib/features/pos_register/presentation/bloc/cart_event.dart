import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:equatable/equatable.dart';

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

final class CartMdrBasisPointsChanged extends CartEvent {
  const CartMdrBasisPointsChanged(this.mdrBasisPoints);

  final int mdrBasisPoints;

  @override
  List<Object?> get props => <Object?>[mdrBasisPoints];
}

final class CartCleared extends CartEvent {
  const CartCleared();
}

final class CartOrderParked extends CartEvent {
  const CartOrderParked({this.note});

  final String? note;

  @override
  List<Object?> get props => <Object?>[note];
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
  const CartHeldOrdersCountUpdated({required this.count, required this.heldOrders});

  final int count;
  final List<Order> heldOrders;

  @override
  List<Object?> get props => <Object?>[count, heldOrders];
}
