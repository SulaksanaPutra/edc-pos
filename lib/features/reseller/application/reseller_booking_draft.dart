import 'package:equatable/equatable.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/value_objects/money.dart';

final class ResellerBookingDraft extends Equatable {
  const ResellerBookingDraft({
    this.guestName = '',
    this.day,
    this.minuteOfDay,
    this.note = '',
    this.paymentPlan = ResellerPaymentPlan.full,
  });

  final String guestName;
  final DateTime? day;
  final int? minuteOfDay;
  final String note;
  final ResellerPaymentPlan paymentPlan;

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

  ResellerBookingRequest toRequest(AppLanguage language, {required Money totalMinor}) {
    final time = scheduledAt;
    final name = guestName.trim();
    if (time == null || name.isEmpty) {
      throw StateError('A reseller sale needs a customer name and a time.');
    }
    final trimmedNote = note.trim();
    return ResellerBookingRequest(
      guestName: name,
      scheduledAtMs: time.millisecondsSinceEpoch,
      scheduledTimeLabel: DateTimeFormatter.formatDateTime(time, language: language),
      totalMinor: totalMinor,
      paymentPlan: paymentPlan,
      note: trimmedNote.isEmpty ? null : trimmedNote,
    );
  }

  ResellerBookingDraft copyWith({
    String? guestName,
    DateTime? day,
    int? minuteOfDay,
    String? note,
    ResellerPaymentPlan? paymentPlan,
  }) => ResellerBookingDraft(
    guestName: guestName ?? this.guestName,
    day: day ?? this.day,
    minuteOfDay: minuteOfDay ?? this.minuteOfDay,
    note: note ?? this.note,
    paymentPlan: paymentPlan ?? this.paymentPlan,
  );

  @override
  List<Object?> get props => <Object?>[guestName, day, minuteOfDay, note, paymentPlan];
}
