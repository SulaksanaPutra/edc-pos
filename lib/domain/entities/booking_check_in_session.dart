import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

@immutable
final class BookingCheckInSession extends Equatable {
  const BookingCheckInSession({
    required this.sessionId,
    required this.terminalId,
    required this.qrPayload,
    required this.expiresAtServerMs,
    this.issuedAtServerMs = 0,
    this.watermark = '',
  });

  factory BookingCheckInSession.fromJson(Map<String, Object?> json) {
    final sessionId = _req<String>(json, 'sessionId').trim();
    if (sessionId.isEmpty) {
      throw const FormatException('Missing or invalid sessionId');
    }
    final terminalId = _optNonEmptyString(json, 'terminalId') ?? 'POS-TERM-01';
    final qrPayload = _req<String>(json, 'qrPayload').trim();
    if (qrPayload.isEmpty) {
      throw const FormatException('Missing or invalid qrPayload');
    }
    final expiresAt = json['expiresAtServerMs'];
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final expiresAtServerMs = expiresAt is int ? expiresAt : nowMs + 60000;
    final issuedAt = json['issuedAtServerMs'];
    final issuedAtServerMs = issuedAt is int ? issuedAt : expiresAtServerMs - 60000;
    final watermark =
        _optNonEmptyString(json, 'watermark') ?? _optNonEmptyString(json, 'signature') ?? '';

    return BookingCheckInSession(
      sessionId: sessionId,
      terminalId: terminalId,
      qrPayload: qrPayload,
      issuedAtServerMs: issuedAtServerMs,
      expiresAtServerMs: expiresAtServerMs,
      watermark: watermark,
    );
  }

  final String sessionId;
  final String terminalId;
  final String qrPayload;
  final int issuedAtServerMs;
  final int expiresAtServerMs;
  final String watermark;

  Map<String, Object?> toJson() => <String, Object?>{
    'sessionId': sessionId,
    'terminalId': terminalId,
    'qrPayload': qrPayload,
    'issuedAtServerMs': issuedAtServerMs,
    'expiresAtServerMs': expiresAtServerMs,
    'watermark': watermark,
  };

  @override
  List<Object?> get props => <Object?>[
    sessionId,
    terminalId,
    qrPayload,
    issuedAtServerMs,
    expiresAtServerMs,
    watermark,
  ];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}

String? _optNonEmptyString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is String && value.trim().isNotEmpty) {
    return value.trim();
  }
  return null;
}
