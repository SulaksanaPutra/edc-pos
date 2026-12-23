import 'dart:io';

import 'package:aegistill_mpos/core/time/dual_clock.dart';

/// Production [DualClock] backed by a monotonic [Stopwatch] and an injectable
/// wall-clock source synced against RFC 7231 HTTP `Date` / NTP epoch millis.
final class SystemDualClock implements DualClock {
  SystemDualClock({Stopwatch? stopwatch, int Function()? wallClockMsProvider})
    : _stopwatch = stopwatch ?? Stopwatch(),
      _wallClockMsProvider = wallClockMsProvider ?? _defaultWallClockMs {
    if (!_stopwatch.isRunning) {
      _stopwatch.start();
    }
  }

  final Stopwatch _stopwatch;
  final int Function() _wallClockMsProvider;

  int _lastMonotonicMs = 0;
  int _clockDriftMs = 0;
  int? _syncedServerEpochMs;
  int? _syncedAtMonotonicMs;

  static int _defaultWallClockMs() => DateTime.now().toUtc().millisecondsSinceEpoch;

  @override
  int get monotonicMs {
    final elapsed = _stopwatch.elapsedMilliseconds;
    if (elapsed > _lastMonotonicMs) {
      _lastMonotonicMs = elapsed;
    }
    return _lastMonotonicMs;
  }

  @override
  int get serverSyncedMs {
    final anchorServerMs = _syncedServerEpochMs;
    final anchorMonotonicMs = _syncedAtMonotonicMs;
    if (anchorServerMs != null && anchorMonotonicMs != null) {
      final delta = monotonicMs - anchorMonotonicMs;
      return anchorServerMs + delta;
    }
    return _wallClockMsProvider() + _clockDriftMs;
  }

  @override
  int get clockDriftMs => _clockDriftMs;

  @override
  void syncServerTime(int serverEpochMs) {
    final localWallMs = _wallClockMsProvider();
    _clockDriftMs = serverEpochMs - localWallMs;
    _syncedServerEpochMs = serverEpochMs;
    _syncedAtMonotonicMs = monotonicMs;
  }

  /// Parses an RFC 7231 HTTP `Date` header and updates server clock offset.
  /// Returns `true` when [httpDateHeader] parsed cleanly and synced.
  bool syncFromHttpDate(String? httpDateHeader) {
    final parsedEpochMs = parseHttpDateMs(httpDateHeader);
    if (parsedEpochMs == null) {
      return false;
    }
    syncServerTime(parsedEpochMs);
    return true;
  }

  /// Parses an RFC 7231 HTTP `Date` string into UTC epoch milliseconds.
  /// Returns `null` when missing, empty, or malformed.
  static int? parseHttpDateMs(String? httpDateHeader) {
    if (httpDateHeader == null) {
      return null;
    }
    final trimmed = httpDateHeader.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return HttpDate.parse(trimmed).toUtc().millisecondsSinceEpoch;
    } on HttpException {
      return null;
    } on FormatException {
      return null;
    }
  }
}
