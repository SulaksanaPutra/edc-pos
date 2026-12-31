import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_check_in_session.dart';
import 'package:pos/domain/value_objects/notice.dart';

enum BookingLookupPhase { idle, loading, found, checkingIn, checkedIn, error }

final class BookingLookupState extends Equatable {
  const BookingLookupState({
    this.phase = BookingLookupPhase.idle,
    this.session,
    this.isCreatingSession = false,
    this.booking,
    this.errorMessage,
    this.lastQueriedCode,
  });

  final BookingLookupPhase phase;
  final BookingCheckInSession? session;
  final bool isCreatingSession;
  final Booking? booking;
  final Notice? errorMessage;
  final String? lastQueriedCode;

  bool get isBusy => phase == BookingLookupPhase.loading || phase == BookingLookupPhase.checkingIn;

  BookingLookupState copyWith({
    BookingLookupPhase? phase,
    BookingCheckInSession? session,
    bool clearSession = false,
    bool? isCreatingSession,
    Booking? booking,
    bool clearBooking = false,
    Notice? errorMessage,
    bool clearErrorMessage = false,
    String? lastQueriedCode,
    bool clearLastQueriedCode = false,
  }) {
    return BookingLookupState(
      phase: phase ?? this.phase,
      session: clearSession ? null : (session ?? this.session),
      isCreatingSession: isCreatingSession ?? this.isCreatingSession,
      booking: clearBooking ? null : (booking ?? this.booking),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      lastQueriedCode: clearLastQueriedCode ? null : (lastQueriedCode ?? this.lastQueriedCode),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    phase,
    session,
    isCreatingSession,
    booking,
    errorMessage,
    lastQueriedCode,
  ];
}
