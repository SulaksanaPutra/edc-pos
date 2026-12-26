/// Structured staging telemetry event for `[WAL]`, `[HAL]`, and `[FSM]` streams (`#83`).
class ChaosTelemetryEvent {
  const ChaosTelemetryEvent({
    required this.channel,
    required this.faultCode,
    required this.message,
    required this.monotonicMs,
  });

  final String channel;
  final String faultCode;
  final String message;
  final int monotonicMs;

  String get formattedLine => '[$channel] $faultCode: $message';
}
