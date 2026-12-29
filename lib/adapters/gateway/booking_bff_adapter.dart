import 'package:dio/dio.dart';
import 'package:pos/domain/entities/venue_booking.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/ports/booking_port.dart';

final class BookingBffAdapter implements BookingPort {
  BookingBffAdapter({Dio? dio}) : _dio = dio;

  final Dio? _dio;

  final Map<String, VenueBooking> _offlineBookings = <String, VenueBooking>{
    'VIP-101': const VenueBooking(
      bookingCode: 'VIP-101',
      guestName: 'Raka Pratama',
      tableLabel: 'VIP Sofa 01',
      partySize: 6,
      totalAmountMinor: 3000000,
      paidAmountMinor: 1500000,
      remainingBalanceMinor: 1500000,
      status: BookingStatus.depositPaid,
      affiliateCode: 'AFF-BALI01',
      affiliateName: 'Made Surya',
      scheduledTimeLabel: '21:00 WITA',
      notes: 'Includes 1 welcome bottle',
    ),
    'TBL-202': const VenueBooking(
      bookingCode: 'TBL-202',
      guestName: 'Nadia Putri',
      tableLabel: 'Poolside Daybed B-04',
      partySize: 4,
      totalAmountMinor: 2000000,
      paidAmountMinor: 0,
      remainingBalanceMinor: 2000000,
      status: BookingStatus.pendingPayment,
      affiliateCode: 'AFF-CANGGU',
      affiliateName: 'Dewa Mahendra',
      scheduledTimeLabel: '19:30 WITA',
    ),
    'GL-888': const VenueBooking(
      bookingCode: 'GL-888',
      guestName: 'Kevin Wijaya',
      tableLabel: 'Guest List Entry',
      partySize: 2,
      totalAmountMinor: 0,
      paidAmountMinor: 0,
      remainingBalanceMinor: 0,
      status: BookingStatus.paid,
      affiliateCode: 'AFF-BALI01',
      affiliateName: 'Made Surya',
      scheduledTimeLabel: '22:00 WITA',
    ),
    'USED-001': const VenueBooking(
      bookingCode: 'USED-001',
      guestName: 'Sinta Dewi',
      tableLabel: 'VIP Table 03',
      partySize: 4,
      totalAmountMinor: 2500000,
      paidAmountMinor: 2500000,
      remainingBalanceMinor: 0,
      status: BookingStatus.checkedIn,
      scheduledTimeLabel: '20:00 WITA',
    ),
  };

  static String normalizeCode(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final upper = trimmed.toUpperCase();
    if (upper.startsWith('BOOKING:')) {
      return upper.substring('BOOKING:'.length).trim();
    }
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme) {
      final queryCode = uri.queryParameters['code'] ?? uri.queryParameters['bookingCode'];
      if (queryCode != null && queryCode.trim().isNotEmpty) {
        return queryCode.trim().toUpperCase();
      }
      if (uri.pathSegments.isNotEmpty) {
        return uri.pathSegments.last.trim().toUpperCase();
      }
    }
    return upper;
  }

  @override
  Future<BookingLookupResult> lookupBooking({required String code}) async {
    final normalized = normalizeCode(code);
    if (normalized.isEmpty) {
      return const BookingLookupFailure('Enter a booking code or scan a QR pass.');
    }

    final dio = _dio;
    if (dio == null) {
      return _lookupOffline(normalized);
    }

    try {
      final response = await dio.get<Map<String, Object?>>(
        '/v1/bookings/${Uri.encodeComponent(normalized)}',
      );
      final data = response.data;
      if (data == null) {
        return const BookingLookupFailure('Could not load booking details. Please try again.');
      }
      return BookingLookupSuccess(VenueBooking.fromJson(data));
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return BookingLookupFailure(message.trim());
        }
      }
      if (error.response?.statusCode == 404) {
        return BookingLookupFailure('Booking "$normalized" was not found.');
      }
      if (error.response?.statusCode == 400) {
        return const BookingLookupFailure('Invalid booking code. Please check and try again.');
      }
      return const BookingLookupFailure('Unable to verify booking right now. Please try again.');
    } on FormatException {
      return const BookingLookupFailure('Booking details could not be read. Please try again.');
    }
  }

  @override
  Future<BookingCheckInResult> confirmCheckIn({
    required String bookingCode,
    String? orderId,
  }) async {
    final normalized = normalizeCode(bookingCode);
    if (normalized.isEmpty) {
      return const BookingCheckInFailure('Missing booking code.');
    }

    final dio = _dio;
    if (dio == null) {
      return _confirmCheckInOffline(normalized);
    }

    try {
      final response = await dio.post<Map<String, Object?>>(
        '/v1/bookings/${Uri.encodeComponent(normalized)}/check-in',
        data: <String, Object?>{if (orderId != null) 'orderId': orderId},
      );
      final data = response.data;
      if (data == null) {
        return const BookingCheckInFailure('Could not confirm check-in. Please try again.');
      }
      return BookingCheckInSuccess(VenueBooking.fromJson(data));
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return BookingCheckInFailure(message.trim());
        }
      }
      if (error.response?.statusCode == 404) {
        return BookingCheckInFailure('Booking "$normalized" was not found.');
      }
      if (error.response?.statusCode == 409) {
        return const BookingCheckInFailure('This booking has already been checked in.');
      }
      return const BookingCheckInFailure('Unable to confirm check-in right now. Please try again.');
    } on FormatException {
      return const BookingCheckInFailure('Check-in response could not be read. Please try again.');
    }
  }

  BookingLookupResult _lookupOffline(String normalized) {
    final booking = _offlineBookings[normalized];
    if (booking == null) {
      return BookingLookupFailure('Booking "$normalized" was not found.');
    }
    return BookingLookupSuccess(booking);
  }

  BookingCheckInResult _confirmCheckInOffline(String normalized) {
    final existing = _offlineBookings[normalized];
    if (existing == null) {
      return BookingCheckInFailure('Booking "$normalized" was not found.');
    }
    if (existing.status == BookingStatus.checkedIn) {
      return const BookingCheckInFailure('This booking has already been checked in.');
    }
    if (!existing.status.canCheckIn) {
      return const BookingCheckInFailure('This booking can no longer be checked in.');
    }
    final updated = existing.copyWith(
      status: BookingStatus.checkedIn,
      paidAmountMinor: existing.totalAmountMinor,
      remainingBalanceMinor: 0,
    );
    _offlineBookings[normalized] = updated;
    return BookingCheckInSuccess(updated);
  }
}
