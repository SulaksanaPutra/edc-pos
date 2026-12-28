class QrisExpiryGuard {
  const QrisExpiryGuard._();

  static const int qrTtlMs = 300000;
  static const int pollDebounceMs = 5000;
  static const int lateWebhookGraceMs = 60000;

  static int remainingTtlMs({required int startedMonotonicMs, required int nowMonotonicMs}) {
    final elapsed = nowMonotonicMs - startedMonotonicMs;
    if (elapsed <= 0) {
      return qrTtlMs;
    }
    final remaining = qrTtlMs - elapsed;
    return remaining > 0 ? remaining : 0;
  }

  static bool isExpired({required int startedMonotonicMs, required int nowMonotonicMs}) =>
      remainingTtlMs(startedMonotonicMs: startedMonotonicMs, nowMonotonicMs: nowMonotonicMs) == 0;

  static String formatCountdown(int remainingMs) {
    final clamped = remainingMs > 0 ? remainingMs : 0;
    final totalSeconds = clamped ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  static bool canManualPoll({required int? lastPollMonotonicMs, required int nowMonotonicMs}) {
    if (lastPollMonotonicMs == null) {
      return true;
    }
    return nowMonotonicMs - lastPollMonotonicMs >= pollDebounceMs;
  }

  static bool shouldRecordLateQrisException({
    required int expiredAtMonotonicMs,
    required int webhookMonotonicMs,
    required bool isTerminalExpired,
  }) {
    if (!isTerminalExpired) {
      return false;
    }
    final elapsedAfterExpiry = webhookMonotonicMs - expiredAtMonotonicMs;
    return elapsedAfterExpiry >= 0 && elapsedAfterExpiry <= lateWebhookGraceMs;
  }
}
