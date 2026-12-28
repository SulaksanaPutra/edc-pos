import 'package:intl/intl.dart';

abstract final class AegisDateTimeFormatter {
  static final DateFormat _dateTimeFormat = DateFormat('d MMM yyyy, HH:mm', 'en_US');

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
