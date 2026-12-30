import 'package:pos/core/capabilities/context/register_cart_snapshot.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/catalog_item.dart';

abstract interface class RegisterCartGateway {
  RegisterCartSnapshot get current;

  Stream<RegisterCartSnapshot> get stream;

  void addCatalogItem(CatalogItem item);

  void addCustomItem({required String name, required int unitPriceMinor});

  void redeemCoupon(String code);

  void removeCoupon();

  void applyBookingCheckIn(Booking booking);
}
