import 'package:pos/domain/enums/app_language.dart';

abstract final class DateTimeFormatter {
  static const List<String> _englishMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const List<String> _indonesianMonths = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static String twoDigits(int value) => value.toString().padLeft(2, '0');

  static String formatTime(DateTime value) => '${twoDigits(value.hour)}:${twoDigits(value.minute)}';

  static String formatMinuteOfDay(int minutes) =>
      '${twoDigits(minutes ~/ 60)}:${twoDigits(minutes % 60)}';

  static String formatDate(DateTime value, {AppLanguage language = AppLanguage.fallback}) {
    final months = switch (language) {
      AppLanguage.english => _englishMonths,
      AppLanguage.indonesian => _indonesianMonths,
    };
    return '${value.day} ${months[value.month - 1]} ${value.year}';
  }

  static String formatMinutesSeconds(int remainingMs) {
    final totalSeconds = remainingMs <= 0 ? 0 : (remainingMs + 999) ~/ 1000;
    return '${twoDigits(totalSeconds ~/ 60)}:${twoDigits(totalSeconds % 60)}';
  }

  static String formatServerTimestamp(
    int epochMs, {
    AppLanguage language = AppLanguage.fallback,
    Duration? offsetOverride,
    String? timeZoneNameOverride,
  }) {
    final utc = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true);
    return formatDateTime(
      utc,
      language: language,
      offsetOverride: offsetOverride,
      timeZoneNameOverride: timeZoneNameOverride,
    );
  }

  static String formatDateTime(
    DateTime dateTime, {
    AppLanguage language = AppLanguage.fallback,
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

    final formatted = _formatLocal(displayDt, language);
    final zoneLabel = resolveTimeZoneLabel(offset, timeZoneName: rawZoneName);
    return '$formatted $zoneLabel';
  }

  static String _formatLocal(DateTime value, AppLanguage language) =>
      '${formatDate(value, language: language)}, ${formatTime(value)}';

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
    return 'UTC$sign$hours:${twoDigits(minutes)}';
  }
}
