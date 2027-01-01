import 'package:equatable/equatable.dart';

final class ResellerBookingRequest extends Equatable {
  const ResellerBookingRequest({
    required this.guestName,
    required this.scheduledAtMs,
    required this.scheduledTimeLabel,
    this.note,
  });

  factory ResellerBookingRequest.fromJson(Map<String, Object?> json) => ResellerBookingRequest(
    guestName: _req<String>(json, 'guestName'),
    scheduledAtMs: _req<int>(json, 'scheduledAtMs'),
    scheduledTimeLabel: _req<String>(json, 'scheduledTimeLabel'),
    note: json['note'] == null ? null : _req<String>(json, 'note'),
  );

  final String guestName;
  final int scheduledAtMs;
  final String scheduledTimeLabel;
  final String? note;

  Map<String, Object?> toJson() => <String, Object?>{
    'guestName': guestName,
    'scheduledAtMs': scheduledAtMs,
    'scheduledTimeLabel': scheduledTimeLabel,
    'note': note,
  };

  @override
  List<Object?> get props => <Object?>[guestName, scheduledAtMs, scheduledTimeLabel, note];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
