import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_check_in_session.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/store_settings_port.dart';

final class BookingBffAdapter implements BookingPort {
  BookingBffAdapter({required Dio dio, required StoreSettingsPort storeSettings, Dio? sessionDio})
    : _dio = dio,
      _storeSettings = storeSettings,
      _sessionDio = sessionDio ?? dio;

  final Dio _dio;
  final Dio _sessionDio;
  final StoreSettingsPort _storeSettings;

  Future<Currency> _currency() async => (await _storeSettings.requireMoneySettings()).currency;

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
  Future<BookingCheckInSession> createCheckInSession({required String terminalId}) async {
    final resolvedTerminal = terminalId.trim().isEmpty ? 'POS-TERM-01' : terminalId.trim();
    final response = await _sessionDio.post<Map<String, Object?>>(
      '/v1/bookings/sessions',
      data: <String, Object?>{'terminalId': resolvedTerminal},
    );
    final data = response.data;
    if (data == null) {
      throw const FormatException('Empty booking check-in session response.');
    }
    return BookingCheckInSession.fromJson(data);
  }

  @override
  Stream<Booking> watchCheckInSession({required String sessionId}) {
    final cancelToken = CancelToken();
    StreamSubscription<String>? lineSubscription;
    late final StreamController<Booking> controller;

    Future<void> tearDown() async {
      if (!cancelToken.isCancelled) {
        cancelToken.cancel('closed');
      }
      final cancelFuture = lineSubscription?.cancel();
      lineSubscription = null;
      if (cancelFuture != null) {
        await cancelFuture;
      }
      if (!controller.isClosed) {
        await controller.close();
      }
    }

    controller = StreamController<Booking>(
      onListen: () {
        unawaited(() async {
          try {
            final currency = await _currency();
            final response = await _sessionDio.get<ResponseBody>(
              '/v1/bookings/sessions/${Uri.encodeComponent(sessionId)}/stream',
              cancelToken: cancelToken,
              options: Options(
                responseType: ResponseType.stream,
                receiveTimeout: const Duration(minutes: 10),
                headers: const <String, Object?>{'Accept': 'text/event-stream'},
              ),
            );
            final body = response.data;
            if (body == null || controller.isClosed || cancelToken.isCancelled) {
              await tearDown();
              return;
            }
            final lines = body.stream
                .cast<List<int>>()
                .transform(utf8.decoder)
                .transform(const LineSplitter());

            lineSubscription = lines.listen(
              (line) {
                if (!line.startsWith('data:')) {
                  return;
                }
                final rawPayload = line.substring(5).trim();
                if (rawPayload.isEmpty) {
                  return;
                }
                final booking = _decodeClaimedBooking(rawPayload, currency);
                if (booking != null && !controller.isClosed) {
                  controller.add(booking);
                  unawaited(tearDown());
                }
              },
              onError: (Object _, StackTrace _) {
                unawaited(tearDown());
              },
              onDone: () {
                unawaited(tearDown());
              },
              cancelOnError: true,
            );
          } on DioException {
            await tearDown();
          }
        }());
      },
      onCancel: () async {
        if (!cancelToken.isCancelled) {
          cancelToken.cancel('closed');
        }
        final cancelFuture = lineSubscription?.cancel();
        lineSubscription = null;
        if (cancelFuture != null) {
          await cancelFuture;
        }
      },
    );

    return controller.stream;
  }

  Booking? _decodeClaimedBooking(String rawJson, Currency currency) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, Object?>) {
        final nested = decoded['booking'];
        if (nested is Map<String, Object?>) {
          return Booking.fromJson(nested, currency);
        }
        if (decoded['bookingCode'] is String) {
          return Booking.fromJson(decoded, currency);
        }
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<Result<Booking>> lookupBooking({required String code}) async {
    final normalized = normalizeCode(code);
    if (normalized.isEmpty) {
      return Err<Booking>(
        ResultError(
          message: 'Enter a booking code to look up your reservation.',
          code: NoticeCode.bookingCodeRequired.wireValue,
        ),
      );
    }

    try {
      final response = await _dio.get<Map<String, Object?>>(
        '/v1/bookings/${Uri.encodeComponent(normalized)}',
      );
      final data = response.data;
      if (data == null) {
        return Err<Booking>(
          ResultError(
            message: 'Could not load booking details. Please try again.',
            code: NoticeCode.bookingLoadFailed.wireValue,
          ),
        );
      }
      return Ok<Booking>(Booking.fromJson(data, await _currency()));
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return Err<Booking>(ResultError(message: message.trim()));
        }
      }
      if (error.response?.statusCode == 404) {
        return Err<Booking>(
          ResultError(
            message: 'Booking "$normalized" was not found.',
            code: NoticeCode.bookingNotFound.wireValue,
            subject: normalized,
          ),
        );
      }
      if (error.response?.statusCode == 400) {
        return Err<Booking>(
          ResultError(
            message: 'Invalid booking code. Please check and try again.',
            code: NoticeCode.bookingInvalidCode.wireValue,
          ),
        );
      }
      return Err<Booking>(
        ResultError(
          message: 'Unable to verify booking right now. Please try again.',
          code: NoticeCode.bookingUnreachable.wireValue,
        ),
      );
    } on FormatException {
      return Err<Booking>(
        ResultError(
          message: 'Booking details could not be read. Please try again.',
          code: NoticeCode.bookingUnreadable.wireValue,
        ),
      );
    }
  }

  @override
  Future<Result<Booking>> confirmCheckIn({required String bookingCode, String? orderId}) async {
    final normalized = normalizeCode(bookingCode);
    if (normalized.isEmpty) {
      return Err<Booking>(
        ResultError(
          message: 'Missing booking code.',
          code: NoticeCode.bookingCodeRequired.wireValue,
        ),
      );
    }

    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/bookings/${Uri.encodeComponent(normalized)}/check-in',
        data: <String, Object?>{if (orderId != null) 'orderId': orderId},
      );
      final data = response.data;
      if (data == null) {
        return Err<Booking>(
          ResultError(
            message: 'Could not confirm check-in. Please try again.',
            code: NoticeCode.checkInFailed.wireValue,
          ),
        );
      }
      return Ok<Booking>(Booking.fromJson(data, await _currency()));
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return Err<Booking>(ResultError(message: message.trim()));
        }
      }
      if (error.response?.statusCode == 404) {
        return Err<Booking>(
          ResultError(
            message: 'Booking "$normalized" was not found.',
            code: NoticeCode.bookingNotFound.wireValue,
            subject: normalized,
          ),
        );
      }
      if (error.response?.statusCode == 409) {
        return Err<Booking>(
          ResultError(
            message: 'This booking has already been checked in.',
            code: NoticeCode.checkInAlreadyDone.wireValue,
          ),
        );
      }
      return Err<Booking>(
        ResultError(
          message: 'Unable to confirm check-in right now. Please try again.',
          code: NoticeCode.checkInUnreachable.wireValue,
        ),
      );
    } on FormatException {
      return Err<Booking>(
        ResultError(
          message: 'Check-in response could not be read. Please try again.',
          code: NoticeCode.checkInUnreadable.wireValue,
        ),
      );
    }
  }

  @override
  Future<void> dispose() async {}
}
