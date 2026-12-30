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
      final response = await _dio.get<List<Object?>>('/v1/tenants/lumina/bookings');
      final rawList = response.data;
      if (rawList == null) {
        return const Err<List<LuminaBooking>>(
          ResultError(code: 'EMPTY_RESPONSE', message: 'Could not load today’s bookings.'),
        );
      }
      final bookings = rawList
          .whereType<Map<Object?, Object?>>()
          .map(
            (entry) => LuminaBooking.fromJson(
              entry.map((key, value) => MapEntry<String, Object?>(key.toString(), value)),
            ),
          )
          .toList(growable: false);
      return Ok<List<LuminaBooking>>(bookings);
    } on DioException catch (error) {
      return Err<List<LuminaBooking>>(
        ResultError(
          code: 'NETWORK_ERROR',
          message: error.message ?? 'Could not reach the booking server.',
        ),
      );
    } on FormatException catch (error) {
      return Err<List<LuminaBooking>>(
        ResultError(code: 'INVALID_RESPONSE', message: error.message),
      );
    }
  }

  @override
  Future<Result<LuminaBooking>> checkInBooking({required LuminaBooking booking}) async {
    try {
      final encodedCode = Uri.encodeComponent(booking.code);
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/tenants/lumina/bookings/$encodedCode/check-in',
      );
      final data = response.data;
      final statusRaw = data?['statusLabel'];
      final updatedStatus = statusRaw is String && statusRaw.trim().isNotEmpty
          ? statusRaw.trim()
          : 'Checked In';
      return Ok<LuminaBooking>(booking.copyWith(statusLabel: updatedStatus));
    } on DioException catch (error) {
      return Err<LuminaBooking>(
        ResultError(
          code: 'CHECK_IN_FAILED',
          message: error.message ?? 'Could not check in booking ${booking.code}.',
        ),
      );
    }
  }
}
