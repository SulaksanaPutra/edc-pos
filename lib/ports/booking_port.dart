import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_check_in_session.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class BookingPort {
  Future<BookingCheckInSession> createCheckInSession({required String terminalId});

  Stream<Booking> watchCheckInSession({required String sessionId});

  Future<Result<Booking>> lookupBooking({required String code});

  Future<Result<Booking>> confirmCheckIn({required String bookingCode, String? orderId});

  Future<void> dispose();
}
