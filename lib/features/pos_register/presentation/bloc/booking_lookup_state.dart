import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/venue_booking.dart';

enum BookingLookupPhase { idle, loading, found, checkingIn, checkedIn, error }

final class BookingLookupState extends Equatable {
  const BookingLookupState({
    this.phase = BookingLookupPhase.idle,
    this.booking,
    this.errorMessage,
    this.lastQueriedCode,
  });

  final BookingLookupPhase phase;
  final VenueBooking? booking;
  final String? errorMessage;
  final String? lastQueriedCode;

  bool get isBusy => phase == BookingLookupPhase.loading || phase == BookingLookupPhase.checkingIn;

  BookingLookupState copyWith({
    BookingLookupPhase? phase,
    VenueBooking? booking,
    bool clearBooking = false,
    String? errorMessage,
    bool clearErrorMessage = false,
    String? lastQueriedCode,
    bool clearLastQueriedCode = false,
  }) {
    return BookingLookupState(
      phase: phase ?? this.phase,
      booking: clearBooking ? null : (booking ?? this.booking),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      lastQueriedCode: clearLastQueriedCode ? null : (lastQueriedCode ?? this.lastQueriedCode),
    );
  }

  @override
  List<Object?> get props => <Object?>[phase, booking, errorMessage, lastQueriedCode];
}
