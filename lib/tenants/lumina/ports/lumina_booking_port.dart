import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';

abstract interface class LuminaBookingPort implements BookingCheckInPort {
  Future<Result<List<LuminaBooking>>> listTodayBookings();

  @override
  Future<Result<String>> confirmCheckIn({required String bookingCode, String? orderId});
}
