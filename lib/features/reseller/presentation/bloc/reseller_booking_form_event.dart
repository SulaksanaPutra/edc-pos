import 'package:equatable/equatable.dart';

sealed class ResellerBookingFormEvent extends Equatable {
  const ResellerBookingFormEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ResellerBookingFormNameChanged extends ResellerBookingFormEvent {
  const ResellerBookingFormNameChanged(this.guestName);

  final String guestName;

  @override
  List<Object?> get props => <Object?>[guestName];
}

final class ResellerBookingFormDaySelected extends ResellerBookingFormEvent {
  const ResellerBookingFormDaySelected(this.day);

  final DateTime day;

  @override
  List<Object?> get props => <Object?>[day];
}

final class ResellerBookingFormTimeSelected extends ResellerBookingFormEvent {
  const ResellerBookingFormTimeSelected(this.minuteOfDay);

  final int minuteOfDay;

  @override
  List<Object?> get props => <Object?>[minuteOfDay];
}

final class ResellerBookingFormNoteChanged extends ResellerBookingFormEvent {
  const ResellerBookingFormNoteChanged(this.note);

  final String note;

  @override
  List<Object?> get props => <Object?>[note];
}

final class ResellerBookingFormSubmitted extends ResellerBookingFormEvent {
  const ResellerBookingFormSubmitted();
}
