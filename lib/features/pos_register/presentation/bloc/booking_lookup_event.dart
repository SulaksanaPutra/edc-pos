import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/booking.dart';

sealed class BookingLookupEvent extends Equatable {
  const BookingLookupEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class BookingLookupSessionStarted extends BookingLookupEvent {
  const BookingLookupSessionStarted();
}

final class BookingLookupSessionClaimed extends BookingLookupEvent {
  const BookingLookupSessionClaimed(this.booking);

  final Booking booking;

  @override
  List<Object?> get props => <Object?>[booking];
}

final class BookingLookupCodeSubmitted extends BookingLookupEvent {
  const BookingLookupCodeSubmitted(this.rawCode);

  final String rawCode;

  @override
  List<Object?> get props => <Object?>[rawCode];
}

final class BookingLookupFreeCheckInConfirmed extends BookingLookupEvent {
  const BookingLookupFreeCheckInConfirmed();
}

final class BookingLookupResetRequested extends BookingLookupEvent {
  const BookingLookupResetRequested();
}
