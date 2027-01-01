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
    this.partAmountMinor,
  });

  final String guestName;
  final DateTime? day;
  final int? minuteOfDay;
  final String note;
  final ResellerPaymentPlan paymentPlan;
  final Money? partAmountMinor;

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

  Money dueNow(Money total) => switch (paymentPlan) {
    ResellerPaymentPlan.full => total,
    ResellerPaymentPlan.partial => partAmountMinor ?? Money((total.minor + 1) ~/ 2, total.currency),
    ResellerPaymentPlan.atCheckIn => Money.zero(total.currency),
  };

  bool isAmountValidFor(Money total) {
    final due = dueNow(total);
    return paymentPlan != ResellerPaymentPlan.partial || (due.isPositive && due < total);
  }

  bool isReadyAt(int nowServerMs, {required Money total}) =>
      guestName.trim().isNotEmpty &&
      scheduledAt != null &&
      !isPastAt(nowServerMs) &&
      isAmountValidFor(total);

  ResellerBookingRequest toRequest(AppLanguage language, {required Money totalMinor}) {
    final time = scheduledAt;
    final name = guestName.trim();
    if (time == null || name.isEmpty) {
      throw StateError('A reseller sale needs a customer name and a time.');
    }
    if (!isAmountValidFor(totalMinor)) {
      throw StateError('A part payment must be above zero and below the total.');
    }
    final trimmedNote = note.trim();
    return ResellerBookingRequest(
      guestName: name,
      scheduledAtMs: time.millisecondsSinceEpoch,
      scheduledTimeLabel: DateTimeFormatter.formatDateTime(time, language: language),
      totalMinor: totalMinor,
      paymentPlan: paymentPlan,
      dueNowMinor: dueNow(totalMinor),
      note: trimmedNote.isEmpty ? null : trimmedNote,
    );
  }

  ResellerBookingDraft copyWith({
    String? guestName,
    DateTime? day,
    int? minuteOfDay,
    String? note,
    ResellerPaymentPlan? paymentPlan,
    Money? partAmountMinor,
  }) => ResellerBookingDraft(
    guestName: guestName ?? this.guestName,
    day: day ?? this.day,
    minuteOfDay: minuteOfDay ?? this.minuteOfDay,
    note: note ?? this.note,
    paymentPlan: paymentPlan ?? this.paymentPlan,
    partAmountMinor: partAmountMinor ?? this.partAmountMinor,
  );

  @override
  List<Object?> get props => <Object?>[
    guestName,
    day,
    minuteOfDay,
    note,
    paymentPlan,
    partAmountMinor,
  ];
}
