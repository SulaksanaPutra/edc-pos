import 'package:aegistill_mpos/core/utils/aegis_date_time_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const sampleEpochMs = 1735000000000; // 2024-12-24T00:26:40Z

  group('AegisDateTimeFormatter.formatServerTimestamp', () {
    test('formats UTC+7 as WIB', () {
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          sampleEpochMs,
          offsetOverride: const Duration(hours: 7),
        ),
        equals('24 Dec 2024, 07:26 WIB'),
      );
    });

    test('formats UTC+8 as WITA', () {
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          sampleEpochMs,
          offsetOverride: const Duration(hours: 8),
        ),
        equals('24 Dec 2024, 08:26 WITA'),
      );
    });

    test('formats UTC+9 as WIT', () {
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          sampleEpochMs,
          offsetOverride: const Duration(hours: 9),
        ),
        equals('24 Dec 2024, 09:26 WIT'),
      );
    });

    test('formats UTC+0 as UTC', () {
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          sampleEpochMs,
          offsetOverride: Duration.zero,
        ),
        equals('24 Dec 2024, 00:26 UTC'),
      );
    });

    test('uses timeZoneName override for non-Indonesian offsets when non-empty', () {
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          sampleEpochMs,
          offsetOverride: const Duration(hours: -5),
          timeZoneNameOverride: 'EST',
        ),
        equals('23 Dec 2024, 19:26 EST'),
      );
    });

    test('falls back to UTC±H when non-Indonesian timeZoneName is empty', () {
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          sampleEpochMs,
          offsetOverride: const Duration(hours: -5),
        ),
        equals('23 Dec 2024, 19:26 UTC-5'),
      );
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          sampleEpochMs,
          offsetOverride: const Duration(hours: 5, minutes: 30),
        ),
        equals('24 Dec 2024, 05:56 UTC+5:30'),
      );
    });

    test('handles midnight and year/month rollovers cleanly', () {
      final newYearEveUtc = DateTime.utc(2024, 12, 31, 17, 0);
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          newYearEveUtc.millisecondsSinceEpoch,
          offsetOverride: const Duration(hours: 7),
        ),
        equals('1 Jan 2025, 00:00 WIB'),
      );

      final leapMonthUtc = DateTime.utc(2024, 2, 28, 23, 59);
      expect(
        AegisDateTimeFormatter.formatServerTimestamp(
          leapMonthUtc.millisecondsSinceEpoch,
          offsetOverride: const Duration(hours: 8),
        ),
        equals('29 Feb 2024, 07:59 WITA'),
      );
    });

    test('formatServerTimestamp without override produces d MMM yyyy, HH:mm <TZ>', () {
      final formatted = AegisDateTimeFormatter.formatServerTimestamp(sampleEpochMs);
      expect(
        formatted,
        matches(RegExp(r'^\d{1,2} [A-Z][a-z]{2} \d{4}, \d{2}:\d{2} .+$')),
      );
      expect(formatted, isNot(equals('2024-12-24 00:26:40 UTC')));
    });
  });

  group('AegisDateTimeFormatter.formatDateTime', () {
    test('formats DateTime directly with explicit offset', () {
      final dt = DateTime.utc(2025, 7, 4, 15, 5);
      expect(
        AegisDateTimeFormatter.formatDateTime(
          dt,
          offsetOverride: const Duration(hours: 7),
        ),
        equals('4 Jul 2025, 22:05 WIB'),
      );
    });
  });

  group('AegisDateTimeFormatter.resolveTimeZoneLabel', () {
    test('maps Indonesian and UTC offsets and falls back cleanly', () {
      expect(AegisDateTimeFormatter.resolveTimeZoneLabel(const Duration(hours: 7)), 'WIB');
      expect(AegisDateTimeFormatter.resolveTimeZoneLabel(const Duration(hours: 8)), 'WITA');
      expect(AegisDateTimeFormatter.resolveTimeZoneLabel(const Duration(hours: 9)), 'WIT');
      expect(AegisDateTimeFormatter.resolveTimeZoneLabel(Duration.zero), 'UTC');
      expect(
        AegisDateTimeFormatter.resolveTimeZoneLabel(
          const Duration(hours: 2),
          timeZoneName: 'CEST',
        ),
        'CEST',
      );
      expect(
        AegisDateTimeFormatter.resolveTimeZoneLabel(
          const Duration(hours: 3),
          timeZoneName: '   ',
        ),
        'UTC+3',
      );
    });
  });
}
