import 'package:dio/dio.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/store_settings_port.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';
import 'package:pos/tenants/lumina/ports/lumina_booking_port.dart';

final class LuminaBookingBffAdapter implements LuminaBookingPort {
  const LuminaBookingBffAdapter({required Dio dio, required StoreSettingsPort storeSettings})
    : _dio = dio,
      _storeSettings = storeSettings;

  final Dio _dio;
  final StoreSettingsPort _storeSettings;

  @override
  Future<Result<List<LuminaBooking>>> listTodayBookings() async {
    try {
      final response = await _dio.get<Object?>('/v1/tenants/lumina/bookings');
      final rawList = response.data;
      if (rawList is! List<Object?>) {
        throw const FormatException('Expected a list of bookings');
      }
      final currency = (await _storeSettings.requireMoneySettings()).currency;
      return Ok<List<LuminaBooking>>(
        rawList.map((entry) => _parseBooking(entry, currency)).toList(growable: false),
      );
    } on DioException {
      return Err<List<LuminaBooking>>(
        ResultError(
          code: NoticeCode.bookingListUnavailable.wireValue,
          message: 'Unable to load today’s appointments right now. Please try again.',
        ),
      );
    } on FormatException {
      return Err<List<LuminaBooking>>(
        ResultError(
          code: NoticeCode.bookingListUnreadable.wireValue,
          message: 'Today’s appointments could not be read. Please try again.',
        ),
      );
    }
  }

  LuminaBooking _parseBooking(Object? entry, Currency currency) {
    if (entry is! Map<Object?, Object?>) {
      throw const FormatException('Invalid Lumina booking entry');
    }
    return LuminaBooking.fromJson(
      entry.map((key, value) => MapEntry<String, Object?>(key.toString(), value)),
      currency,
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
      return Err<String>(
        ResultError(
          code: NoticeCode.checkInFailed.wireValue,
          message: 'Could not confirm check-in. Please try again.',
        ),
      );
    } on DioException {
      return Err<String>(
        ResultError(
          code: NoticeCode.checkInFailed.wireValue,
          message: 'Unable to confirm check-in right now. Please try again.',
        ),
      );
    }
  }
}
