import 'package:equatable/equatable.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';

enum LuminaBookingLookupPhase { idle, loading, loaded, checkingIn, checkedIn, error }

final class LuminaBookingLookupState extends Equatable {
  const LuminaBookingLookupState({
    this.phase = LuminaBookingLookupPhase.idle,
    this.bookings = const <LuminaBooking>[],
    this.selectedStylist,
    this.checkedInBooking,
    this.errorMessage,
  });

  final LuminaBookingLookupPhase phase;
  final List<LuminaBooking> bookings;
  final String? selectedStylist;
  final LuminaBooking? checkedInBooking;
  final Notice? errorMessage;

  List<String> get stylists {
    final seen = <String>{};
    final result = <String>[];
    for (final booking in bookings) {
      if (booking.stylistName.isNotEmpty && seen.add(booking.stylistName)) {
        result.add(booking.stylistName);
      }
    }
    return result;
  }

  List<LuminaBooking> get filteredBookings {
    final stylist = selectedStylist;
    if (stylist == null) {
      return bookings;
    }
    return bookings.where((booking) => booking.stylistName == stylist).toList(growable: false);
  }

  bool get isBusy =>
      phase == LuminaBookingLookupPhase.loading || phase == LuminaBookingLookupPhase.checkingIn;

  LuminaBookingLookupState copyWith({
    LuminaBookingLookupPhase? phase,
    List<LuminaBooking>? bookings,
    String? selectedStylist,
    bool clearSelectedStylist = false,
    LuminaBooking? checkedInBooking,
    bool clearCheckedInBooking = false,
    Notice? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return LuminaBookingLookupState(
      phase: phase ?? this.phase,
      bookings: bookings ?? this.bookings,
      selectedStylist: clearSelectedStylist ? null : (selectedStylist ?? this.selectedStylist),
      checkedInBooking: clearCheckedInBooking ? null : (checkedInBooking ?? this.checkedInBooking),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    phase,
    bookings,
    selectedStylist,
    checkedInBooking,
    errorMessage,
  ];
}
