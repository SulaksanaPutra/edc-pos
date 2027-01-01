import 'package:pos/core/capabilities/context/register_cart_gateway.dart';
import 'package:pos/core/capabilities/context/register_cart_snapshot.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';

final class BlocRegisterCartGateway implements RegisterCartGateway {
  const BlocRegisterCartGateway(this._cartBloc);

  final CartBloc _cartBloc;

  RegisterCartSnapshot _mapState(CartState state) {
    return RegisterCartSnapshot(
      isEmpty: state.isEmpty,
      subtotalMinor: state.subtotalMinor,
      discountMinor: state.discountMinor,
      heldOrdersCount: state.heldOrdersCount,
      appliedCoupon: state.appliedCoupon,
      activeBooking: state.activeBooking,
      heldBookingCodes: <String>{
        for (final order in state.heldOrders)
          if (order.heldBooking case final booking?) booking.bookingCode,
      },
    );
  }

  @override
  RegisterCartSnapshot get current => _mapState(_cartBloc.state);

  @override
  Stream<RegisterCartSnapshot> get stream => _cartBloc.stream.map(_mapState);

  @override
  void addCatalogItem(CatalogItem item) {
    _cartBloc.add(CartItemAdded(item));
  }

  @override
  void addCustomItem({required String name, required int unitPriceMinor}) {
    _cartBloc.add(CartCustomItemAdded(name: name, unitPriceMinor: unitPriceMinor));
  }

  @override
  void redeemCoupon(String code) {
    _cartBloc.add(CartCouponRedeemed(code));
  }

  @override
  void removeCoupon() {
    _cartBloc.add(const CartCouponRemoved());
  }

  @override
  void applyBookingCheckIn(Booking booking) {
    _cartBloc.add(CartBookingApplied(booking));
  }
}
