import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_check_in_session.dart';
import 'package:pos/ports/booking_port.dart';

final class BookingBffAdapter implements BookingPort {
  BookingBffAdapter({Dio? dio, Dio? sessionDio}) : _dio = dio, _sessionDio = sessionDio ?? dio;

  final Dio? _dio;
  final Dio? _sessionDio;
  final Random _random = Random.secure();
  int _offlineSessionCounter = 0;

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
    final sessionDio = _sessionDio;
    if (sessionDio != null) {
      try {
        final response = await sessionDio.post<Map<String, Object?>>(
          '/v1/bookings/sessions',
          data: <String, Object?>{'terminalId': resolvedTerminal},
        );
        final data = response.data;
        if (data != null) {
          return BookingCheckInSession.fromJson(data);
        }
      } on DioException {
        return _createOfflineSession(resolvedTerminal);
      } on FormatException {
        return _createOfflineSession(resolvedTerminal);
      }
    }
    return _createOfflineSession(resolvedTerminal);
  }

  BookingCheckInSession _createOfflineSession(String terminalId) {
    _offlineSessionCounter += 1;
    final suffix = _offlineSessionCounter.toString().padLeft(4, '0');
    final idSalt = _randomHex(6);
    final sessionId = 'CHK-$suffix-$idSalt';
    final issuedAtServerMs = DateTime.now().millisecondsSinceEpoch;
    final expiresAtServerMs = issuedAtServerMs + 60000;
    final nonce = _randomHex(12);
    final watermark = _computeOfflineWatermark('$sessionId|$terminalId|$issuedAtServerMs|$nonce');
    return BookingCheckInSession(
      sessionId: sessionId,
      terminalId: terminalId,
      qrPayload: 'CHECKIN:$sessionId:$terminalId:$issuedAtServerMs:$nonce:$watermark',
      issuedAtServerMs: issuedAtServerMs,
      expiresAtServerMs: expiresAtServerMs,
      watermark: watermark,
    );
  }

  String _randomHex(int length) {
    const hexChars = '0123456789ABCDEF';
    final buffer = StringBuffer();
    for (var i = 0; i < length; i += 1) {
      buffer.write(hexChars[_random.nextInt(16)]);
    }
    return buffer.toString();
  }

  String _computeOfflineWatermark(String input) {
    var hashA = 0x811C9DC5;
    var hashB = 0x9E3779B9;
    for (final unit in utf8.encode(input)) {
      hashA = ((hashA ^ unit) * 0x01000193) & 0xFFFFFFFF;
      hashB = ((hashB ^ (unit * 31)) * 0x85EBCA6B) & 0xFFFFFFFF;
    }
    return '${hashA.toRadixString(16).padLeft(8, '0')}${hashB.toRadixString(16).padLeft(8, '0')}'
        .toUpperCase();
  }

  @override
  Stream<Booking> watchCheckInSession({required String sessionId}) {
    final sessionDio = _sessionDio;
    if (sessionDio == null) {
      return const Stream<Booking>.empty();
    }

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
            final response = await sessionDio.get<ResponseBody>(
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
                final booking = _decodeClaimedBooking(rawPayload);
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

  Booking? _decodeClaimedBooking(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map<String, Object?>) {
        final nested = decoded['booking'];
        if (nested is Map<String, Object?>) {
          return Booking.fromJson(nested);
        }
        if (decoded['bookingCode'] is String) {
          return Booking.fromJson(decoded);
        }
      }
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<BookingLookupResult> lookupBooking({required String code}) async {
    final normalized = normalizeCode(code);
    if (normalized.isEmpty) {
      return const BookingLookupFailure('Enter a booking code to look up your reservation.');
    }

    final dio = _dio;
    if (dio == null) {
      return const BookingLookupFailure(
        'Booking service is unavailable. Please connect to the server.',
      );
    }

    try {
      final response = await dio.get<Map<String, Object?>>(
        '/v1/bookings/${Uri.encodeComponent(normalized)}',
      );
      final data = response.data;
      if (data == null) {
        return const BookingLookupFailure('Could not load booking details. Please try again.');
      }
      return BookingLookupSuccess(Booking.fromJson(data));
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
      return const BookingCheckInFailure(
        'Booking service is unavailable. Please connect to the server.',
      );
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
      return BookingCheckInSuccess(Booking.fromJson(data));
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
}
