import 'package:dio/dio.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';
import 'package:pos/tenants/lumina/ports/lumina_booking_port.dart';

final class LuminaBookingBffAdapter implements LuminaBookingPort {
  const LuminaBookingBffAdapter({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<Result<List<LuminaBooking>>> listTodayBookings() async {
    try {
      final response = await _dio.get<Object?>('/v1/tenants/lumina/bookings');
      final rawList = response.data;
      if (rawList is! List<Object?>) {
        throw const FormatException('Expected a list of bookings');
      }
      return Ok<List<LuminaBooking>>(rawList.map(_parseBooking).toList(growable: false));
    } on DioException {
      return const Err<List<LuminaBooking>>(
        ResultError(
          code: 'NETWORK_ERROR',
          message: 'Unable to load today’s appointments right now. Please try again.',
        ),
      );
    } on FormatException {
      return const Err<List<LuminaBooking>>(
        ResultError(
          code: 'INVALID_RESPONSE',
          message: 'Today’s appointments could not be read. Please try again.',
        ),
      );
    }
  }

  LuminaBooking _parseBooking(Object? entry) {
    if (entry is! Map<Object?, Object?>) {
      throw const FormatException('Invalid Lumina booking entry');
    }
    return LuminaBooking.fromJson(
      entry.map((key, value) => MapEntry<String, Object?>(key.toString(), value)),
    );
  }

  @override
  Future<Result<String>> confirmCheckIn({required String bookingCode, String? orderId}) async {
    try {
      final response = await _dio.post<Object?>(
        '/v1/tenants/lumina/bookings/${Uri.encodeComponent(bookingCode)}/check-in',
        data: <String, Object?>{if (orderId != null) 'orderId': orderId},
      );
      final data = response.data;
      final status = data is Map<Object?, Object?> ? data['statusLabel'] : null;
      if (status is String && LuminaBooking.isCheckedInStatus(status)) {
        return Ok<String>(bookingCode);
      }
      return const Err<String>(
        ResultError(
          code: 'CHECK_IN_FAILED',
          message: 'Could not confirm check-in. Please try again.',
        ),
      );
    } on DioException {
      return const Err<String>(
        ResultError(
          code: 'CHECK_IN_FAILED',
          message: 'Unable to confirm check-in right now. Please try again.',
        ),
      );
    }
  }
}
