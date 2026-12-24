/// Local monotonic velocity guard: blocks > 3 card charge attempts per 60s (`#60`).
class EdcCardVelocityGuard {
  EdcCardVelocityGuard({this.maxAttemptsPerWindow = 3, this.windowMs = 60000});

  final int maxAttemptsPerWindow;
  final int windowMs;
  final List<int> _attemptMonotonicTimestampsMs = <int>[];

  void _prune(int nowMonotonicMs) {
    _attemptMonotonicTimestampsMs.removeWhere(
      (timestamp) => nowMonotonicMs - timestamp >= windowMs,
    );
  }

  /// Records a charge attempt at [nowMonotonicMs] and returns whether it is allowed.
  bool tryRecordAttempt(int nowMonotonicMs) {
    _prune(nowMonotonicMs);
    if (_attemptMonotonicTimestampsMs.length >= maxAttemptsPerWindow) {
      return false;
    }
    _attemptMonotonicTimestampsMs.add(nowMonotonicMs);
    return true;
  }

  /// Whether further card charge attempts are currently locked.
  bool isVelocityLocked(int nowMonotonicMs) {
    _prune(nowMonotonicMs);
    return _attemptMonotonicTimestampsMs.length >= maxAttemptsPerWindow;
  }

  /// Number of active attempts within the current monotonic window.
  int attemptsInWindow(int nowMonotonicMs) {
    _prune(nowMonotonicMs);
    return _attemptMonotonicTimestampsMs.length;
  }

  /// Remaining cooldown in milliseconds before the oldest attempt expires.
  int remainingLockMs(int nowMonotonicMs) {
    _prune(nowMonotonicMs);
    if (_attemptMonotonicTimestampsMs.length < maxAttemptsPerWindow) {
      return 0;
    }
    final oldest = _attemptMonotonicTimestampsMs.first;
    final remaining = windowMs - (nowMonotonicMs - oldest);
    return remaining > 0 ? remaining : 0;
  }
}
