import 'package:equatable/equatable.dart';

final class ResellerBookingDraft extends Equatable {
  const ResellerBookingDraft({this.guestName = '', this.day, this.minuteOfDay, this.note = ''});

  final String guestName;
  final DateTime? day;
  final int? minuteOfDay;
  final String note;

  DateTime? get scheduledAt {
    final date = day;
    final minutes = minuteOfDay;
    return date == null || minutes == null
        ? null
        : DateTime(date.year, date.month, date.day, minutes ~/ 60, minutes % 60);
  }

  bool isPastAt(int nowServerMs) {
    final time = scheduledAt;
    return time != null && time.millisecondsSinceEpoch <= nowServerMs;
  }

  bool isReadyAt(int nowServerMs) =>
      guestName.trim().isNotEmpty && scheduledAt != null && !isPastAt(nowServerMs);

  ResellerBookingDraft copyWith({
    String? guestName,
    DateTime? day,
    int? minuteOfDay,
    String? note,
  }) => ResellerBookingDraft(
    guestName: guestName ?? this.guestName,
    day: day ?? this.day,
    minuteOfDay: minuteOfDay ?? this.minuteOfDay,
    note: note ?? this.note,
  );

  @override
  List<Object?> get props => <Object?>[guestName, day, minuteOfDay, note];
}
