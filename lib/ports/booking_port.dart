import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/venue_booking.dart';

sealed class BookingLookupResult extends Equatable {
  const BookingLookupResult();

  @override
  List<Object?> get props => const <Object?>[];
}

final class BookingLookupSuccess extends BookingLookupResult {
  const BookingLookupSuccess(this.booking);

  final VenueBooking booking;

  @override
  List<Object?> get props => <Object?>[booking];
}

final class BookingLookupFailure extends BookingLookupResult {
  const BookingLookupFailure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

sealed class BookingCheckInResult extends Equatable {
  const BookingCheckInResult();

  @override
  List<Object?> get props => const <Object?>[];
}

final class BookingCheckInSuccess extends BookingCheckInResult {
  const BookingCheckInSuccess(this.booking);

  final VenueBooking booking;

  @override
  List<Object?> get props => <Object?>[booking];
}

final class BookingCheckInFailure extends BookingCheckInResult {
  const BookingCheckInFailure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

abstract interface class BookingPort {
  Future<BookingLookupResult> lookupBooking({required String code});

  Future<BookingCheckInResult> confirmCheckIn({required String bookingCode, String? orderId});
}
