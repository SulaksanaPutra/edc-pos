import 'package:aegistill_mpos/core/time/dual_clock.dart';

/// Monotonic exponential backoff scheduler (`2s, 4s, 8s, 16s`) for Screen 03C (`#62`, `FIN-06`).
final class TimeoutBackoffScheduler {
  TimeoutBackoffScheduler({
    required DualClock clock,
    this.backoffIntervalsMs = const <int>[2000, 4000, 8000, 16000],
  }) : _clock = clock,
       _lastAttemptMonotonicMs = clock.monotonicMs;

  final DualClock _clock;
  final List<int> backoffIntervalsMs;
  int _attemptNumber = 1;
  int _lastAttemptMonotonicMs;

  int get maxAttempts => backoffIntervalsMs.length + 1;
  int get currentAttempt => _attemptNumber;
  bool get canForceReversalInquiry => _attemptNumber >= maxAttempts;

  int get nextRetryDelayMs {
    final idx = _attemptNumber - 1;
    if (idx < 0 || idx >= backoffIntervalsMs.length) {
      return 0;
    }
    return backoffIntervalsMs[idx];
  }

  int get remainingRetrySeconds {
    final delayMs = nextRetryDelayMs;
    if (delayMs == 0) {
      return 0;
    }
    final elapsed = _clock.monotonicMs - _lastAttemptMonotonicMs;
    final remaining = delayMs - elapsed;
    if (remaining <= 0) {
      return 0;
    }
    return (remaining + 999) ~/ 1000;
  }

  bool get isDueForNextInquiry {
    if (canForceReversalInquiry) {
      return false;
    }
    return _clock.monotonicMs - _lastAttemptMonotonicMs >= nextRetryDelayMs;
  }

  /// Advances to the next inquiry attempt when monotonic delay has elapsed.
  bool recordNextAttempt() {
    if (canForceReversalInquiry) {
      return false;
    }
    _attemptNumber += 1;
    _lastAttemptMonotonicMs = _clock.monotonicMs;
    return true;
  }
}
