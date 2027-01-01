import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class ResellerBookingPort {
  Future<Result<Booking>> createBooking(String orderId);

  Future<Result<int>> createMissingBookings();
}
