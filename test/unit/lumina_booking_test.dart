import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/tenants/lumina/adapters/gateway/lumina_booking_bff_adapter.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';

import 'support/store_money_fixtures.dart';

final class _StubHttpAdapter implements HttpClientAdapter {
  _StubHttpAdapter(this.body, {this.statusCode = 200});

  final Object? body;
  final int statusCode;
  RequestOptions? lastRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastRequest = options;
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

Map<String, Object?> _payload({Object? priceMinor = 65000000, Object? statusLabel = 'Confirmed'}) =>
    <String, Object?>{
      'code': 'apt-104',
      'clientName': 'Maya Kartika',
      'stylistName': 'Nadia',
      'serviceName': 'Balayage Color',
      'timeSlot': '10:30 AM',
      'priceMinor': priceMinor,
      'statusLabel': statusLabel,
    };

LuminaBookingBffAdapter _adapter(_StubHttpAdapter http) => LuminaBookingBffAdapter(
  storeSettings: const FixedStoreSettings(),
  dio: Dio(BaseOptions(baseUrl: 'http://bff.local'))..httpClientAdapter = http,
);

void main() {
  group('LuminaBooking', () {
    test('rejects a negative price and an empty status', () {
      expect(() => LuminaBooking.fromJson(_payload(priceMinor: -1), idr), throwsFormatException);
      expect(() => LuminaBooking.fromJson(_payload(statusLabel: ' '), idr), throwsFormatException);
    });

    test('only arrived or confirmed bookings can be checked in', () {
      bool canCheckIn(String status) =>
          LuminaBooking.fromJson(_payload(statusLabel: status), idr).canCheckIn;

      expect(canCheckIn('Arrived'), isTrue);
      expect(canCheckIn('Confirmed'), isTrue);
      expect(canCheckIn('Checked In'), isFalse);
      expect(canCheckIn('Cancelled'), isFalse);
      expect(canCheckIn('Something Else'), isFalse);
    });

    test('maps to a shared booking that still has the full price due', () {
      final booking = LuminaBooking.fromJson(_payload(), idr).toBooking();

      expect(booking.bookingCode, 'APT-104');
      expect(booking.status, BookingStatus.pendingPayment);
      expect(booking.hasBalanceDue, isTrue);
      expect(booking.remainingBalanceMinor, const Money(65000000, idr));
      expect(booking.items.single.sku, 'APT-104');
      expect(booking.items.single.name, 'Balayage Color (Nadia)');
    });
  });

  group('LuminaBookingBffAdapter.listTodayBookings', () {
    test('returns parsed bookings', () async {
      final result = await _adapter(_StubHttpAdapter(<Object?>[_payload()])).listTodayBookings();

      expect((result as Ok<List<LuminaBooking>>).value.single.code, 'APT-104');
    });

    final badBodies = <String, Object?>{
      'a malformed entry': <Object?>[_payload(), 'broken'],
      'a negative price': <Object?>[_payload(priceMinor: -5)],
      'an object instead of a list': <String, Object?>{'bookings': <Object?>[]},
      'an empty body': null,
    };
    for (final MapEntry(key: name, value: body) in badBodies.entries) {
      test('returns a plain-language error for $name', () async {
        final result = await _adapter(_StubHttpAdapter(body)).listTodayBookings();

        expect(
          (result as Err<List<LuminaBooking>>).error.message,
          'Today’s appointments could not be read. Please try again.',
        );
      });
    }

    test('hides technical details when the server fails', () async {
      final result = await _adapter(
        _StubHttpAdapter(<String, Object?>{}, statusCode: 500),
      ).listTodayBookings();

      expect(
        (result as Err<List<LuminaBooking>>).error.message,
        'Unable to load today’s appointments right now. Please try again.',
      );
    });
  });

  group('LuminaBookingBffAdapter.confirmCheckIn', () {
    test('posts the paid order to the Lumina endpoint', () async {
      final http = _StubHttpAdapter(<String, Object?>{'statusLabel': 'Checked In'});
      final result = await _adapter(http).confirmCheckIn(bookingCode: 'APT-104', orderId: 'ORD-1');

      expect(result, const Ok<String>('APT-104'));
      expect(http.lastRequest?.path, '/v1/tenants/lumina/bookings/APT-104/check-in');
      expect(http.lastRequest?.data, <String, Object?>{'orderId': 'ORD-1'});
    });

    for (final body in <Object?>[
      null,
      <String, Object?>{},
      <String, Object?>{'statusLabel': 'Cancelled'},
    ]) {
      test('fails when the response is $body', () async {
        final result = await _adapter(_StubHttpAdapter(body)).confirmCheckIn(bookingCode: 'X');

        expect(result.isErr, isTrue);
      });
    }

    test('hides technical details when the server fails', () async {
      final result = await _adapter(
        _StubHttpAdapter(<String, Object?>{}, statusCode: 500),
      ).confirmCheckIn(bookingCode: 'X');

      expect(
        (result as Err<String>).error.message,
        'Unable to confirm check-in right now. Please try again.',
      );
    });
  });
}
