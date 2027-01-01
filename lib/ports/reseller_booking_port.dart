import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class ResellerBookingPort {
  Future<Result<Booking>> createBooking(String orderId);

  Future<Result<Booking>> createUnpaidBooking({
    required ResellerSession session,
    required String requestId,
    required ResellerBookingRequest request,
    required List<BookingLineItem> items,
  });

  Future<Result<int>> createMissingBookings();
}
