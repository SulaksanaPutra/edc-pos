import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';

abstract interface class LuminaBookingPort {
  Future<Result<List<LuminaBooking>>> listTodayBookings();

  Future<Result<LuminaBooking>> checkInBooking({required LuminaBooking booking});
}
