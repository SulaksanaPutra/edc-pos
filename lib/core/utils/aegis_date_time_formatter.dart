import 'package:intl/intl.dart';

/// Shared human-readable date/time formatter backed by `intl`.
///
/// Formats UTC epoch milliseconds into device local time using
/// `d MMM yyyy, HH:mm <TZ>` without reading the system clock.
abstract final class AegisDateTimeFormatter {
  static final DateFormat _dateTimeFormat = DateFormat('d MMM yyyy, HH:mm', 'en_US');

  /// Formats [epochMs] as `d MMM yyyy, HH:mm <TZ>` in device local time.
  ///
  /// Optional [offsetOverride] and [timeZoneNameOverride] allow deterministic
  /// formatting in tests without depending on the host timezone.
  static String formatServerTimestamp(
    int epochMs, {
    Duration? offsetOverride,
    String? timeZoneNameOverride,
  }) {
    final utc = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true);
    return formatDateTime(
      utc,
      offsetOverride: offsetOverride,
      timeZoneNameOverride: timeZoneNameOverride,
    );
  }

  /// Formats [dateTime] as `d MMM yyyy, HH:mm <TZ>`.
  ///
  /// Converts to device local time unless [offsetOverride] is supplied.
  static String formatDateTime(
    DateTime dateTime, {
    Duration? offsetOverride,
    String? timeZoneNameOverride,
  }) {
    final DateTime displayDt;
    final Duration offset;
    final String rawZoneName;

    if (offsetOverride != null) {
      displayDt = dateTime.toUtc().add(offsetOverride);
      offset = offsetOverride;
      rawZoneName = timeZoneNameOverride ?? '';
    } else {
      final local = dateTime.toLocal();
      displayDt = local;
      offset = local.timeZoneOffset;
      rawZoneName = timeZoneNameOverride ?? local.timeZoneName;
    }

    final formatted = _dateTimeFormat.format(displayDt);
    final zoneLabel = resolveTimeZoneLabel(offset, timeZoneName: rawZoneName);
    return '$formatted $zoneLabel';
  }

  /// Resolves a short display label for the given UTC [offset].
  ///
  /// Maps Indonesian zones (UTC+7/8/9) to `WIB`/`WITA`/`WIT` and UTC+0 to
  /// `UTC`. For any other offset, uses [timeZoneName] when non-empty, or
  /// `UTC±H` (with `:MM` for non-whole-hour offsets).
  static String resolveTimeZoneLabel(Duration offset, {String timeZoneName = ''}) {
    if (offset == const Duration(hours: 7)) {
      return 'WIB';
    }
    if (offset == const Duration(hours: 8)) {
      return 'WITA';
    }
    if (offset == const Duration(hours: 9)) {
      return 'WIT';
    }
    if (offset == Duration.zero) {
      return 'UTC';
    }
    final trimmed = timeZoneName.trim();
    if (trimmed.isNotEmpty) {
      return trimmed;
    }
    final sign = offset.isNegative ? '-' : '+';
    final absMinutes = offset.inMinutes.abs();
    final hours = absMinutes ~/ 60;
    final minutes = absMinutes % 60;
    if (minutes == 0) {
      return 'UTC$sign$hours';
    }
    return 'UTC$sign$hours:${minutes.toString().padLeft(2, '0')}';
  }
}
