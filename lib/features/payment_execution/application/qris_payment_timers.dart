import 'dart:async';

final class QrisPaymentTimers {
  QrisPaymentTimers({required this.countdownInterval, required this.pollInterval});

  final Duration countdownInterval;
  final Duration? pollInterval;

  Timer? _countdownTimer;
  Timer? _pollTimer;

  void start({required void Function() onCountdown, required void Function() onPoll}) {
    stop();
    _countdownTimer = Timer.periodic(countdownInterval, (_) => onCountdown());
    final interval = pollInterval;
    if (interval != null) {
      _pollTimer = Timer.periodic(interval, (_) => onPoll());
    }
  }

  void stopCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
  }

  void stop() {
    stopCountdown();
    _pollTimer?.cancel();
    _pollTimer = null;
  }
}
