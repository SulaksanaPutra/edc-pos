final class EdcCardVelocityGuard {
  EdcCardVelocityGuard({this.maxAttemptsPerWindow = 3, this.windowMs = 60000});

  final int maxAttemptsPerWindow;
  final int windowMs;
  final List<int> _attemptMonotonicTimestampsMs = <int>[];

  void _prune(int nowMonotonicMs) {
    _attemptMonotonicTimestampsMs.removeWhere(
      (timestamp) => nowMonotonicMs - timestamp >= windowMs,
    );
  }

  bool tryRecordAttempt(int nowMonotonicMs) {
    _prune(nowMonotonicMs);
    if (_attemptMonotonicTimestampsMs.length >= maxAttemptsPerWindow) {
      return false;
    }
    _attemptMonotonicTimestampsMs.add(nowMonotonicMs);
    return true;
  }

  bool isVelocityLocked(int nowMonotonicMs) {
    _prune(nowMonotonicMs);
    return _attemptMonotonicTimestampsMs.length >= maxAttemptsPerWindow;
  }

  int attemptsInWindow(int nowMonotonicMs) {
    _prune(nowMonotonicMs);
    return _attemptMonotonicTimestampsMs.length;
  }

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
