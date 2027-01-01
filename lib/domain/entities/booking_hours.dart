import 'package:equatable/equatable.dart';

final class BookingHours extends Equatable {
  const BookingHours({
    required this.opensAtMinute,
    required this.closesAtMinute,
    required this.slotMinutes,
  });

  factory BookingHours.fromJson(Map<String, Object?> json) {
    final opensAtMinute = _req<int>(json, 'opensAtMinute');
    final closesAtMinute = _req<int>(json, 'closesAtMinute');
    final slotMinutes = _req<int>(json, 'slotMinutes');
    if (opensAtMinute < 0 || closesAtMinute <= opensAtMinute || closesAtMinute > minutesPerDay) {
      throw const FormatException('Booking hours must open before they close on the same day');
    }
    if (slotMinutes <= 0) {
      throw const FormatException('slotMinutes must be greater than zero');
    }
    return BookingHours(
      opensAtMinute: opensAtMinute,
      closesAtMinute: closesAtMinute,
      slotMinutes: slotMinutes,
    );
  }

  static const int minutesPerDay = 24 * 60;

  final int opensAtMinute;
  final int closesAtMinute;
  final int slotMinutes;

  List<int> get startMinutes => <int>[
    for (var minute = opensAtMinute; minute < closesAtMinute; minute += slotMinutes) minute,
  ];

  Map<String, Object?> toJson() => <String, Object?>{
    'opensAtMinute': opensAtMinute,
    'closesAtMinute': closesAtMinute,
    'slotMinutes': slotMinutes,
  };

  @override
  List<Object?> get props => <Object?>[opensAtMinute, closesAtMinute, slotMinutes];
}

T _req<T>(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is T) {
    return value;
  }
  throw FormatException('Missing or invalid $key (expected $T)');
}
