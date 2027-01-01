import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/booking_hours.dart';
import 'package:pos/domain/entities/terminal_config.dart';

import 'support/store_money_fixtures.dart';

void main() {
  test('booking times run from opening until just before closing', () {
    final minutes = testBookingHours.startMinutes;
    expect(minutes.first, 8 * 60);
    expect(minutes.last, 23 * 60 + 45);
    expect(minutes, hasLength(64));
  });

  test('booking hours survive the payload round trip and may be left out', () {
    expect(TerminalConfig.fromJson(idrTerminalConfig.toJson()), idrTerminalConfig);
    final withoutHours = idrTerminalConfig.toJson()..remove('bookingHours');
    expect(TerminalConfig.fromJson(withoutHours).bookingHours, isNull);
  });

  test('the mock store sends its booking hours', () {
    final document =
        jsonDecode(File('tools/mockoon/bff_mockoon.json').readAsStringSync())
            as Map<String, Object?>;
    final route = (document['routes']! as List<Object?>).cast<Map<String, Object?>>().singleWhere(
      (route) => route['endpoint'] == 'v1/terminal/config',
    );
    final response = (route['responses']! as List<Object?>)
        .cast<Map<String, Object?>>()
        .singleWhere((response) => response['label'] == 'TerminalConfig');
    final body = jsonDecode(response['body']! as String) as Map<String, Object?>;
    expect(TerminalConfig.fromJson(body).bookingHours, testBookingHours);
  });

  for (final (field, value) in <(String, Object?)>[
    ('opensAtMinute', null),
    ('opensAtMinute', -1),
    ('opensAtMinute', 1440),
    ('closesAtMinute', 1441),
    ('closesAtMinute', '24:00'),
    ('slotMinutes', 0),
  ]) {
    test('$field $value is rejected', () {
      final json = testBookingHours.toJson()..[field] = value;
      expect(() => BookingHours.fromJson(json), throwsFormatException);
    });
  }
}
