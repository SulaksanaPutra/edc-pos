import 'package:get_it/get_it.dart';
import 'package:pos/ports/reseller_booking_port.dart';

Future<void> createMissingResellerBookings(GetIt locator) async {
  if (locator.isRegistered<ResellerBookingPort>()) {
    await locator<ResellerBookingPort>().createMissingBookings();
  }
}
