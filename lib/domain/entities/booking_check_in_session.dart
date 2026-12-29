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
    final sessionId = _requireString(json, 'sessionId');
    final terminalId = _optionalString(json, 'terminalId') ?? 'POS-TERM-01';
    final qrPayload = _requireString(json, 'qrPayload');
    final expiresAt = json['expiresAtServerMs'];
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final expiresAtServerMs = expiresAt is int ? expiresAt : nowMs + 60000;
    final issuedAt = json['issuedAtServerMs'];
    final issuedAtServerMs = issuedAt is int ? issuedAt : expiresAtServerMs - 60000;
    final watermark =
        _optionalString(json, 'watermark') ?? _optionalString(json, 'signature') ?? '';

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

  static String _requireString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    throw FormatException('Missing or invalid $key');
  }

  static String? _optionalString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String && value.trim().isNotEmpty) {
      return value.trim();
    }
    return null;
  }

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
