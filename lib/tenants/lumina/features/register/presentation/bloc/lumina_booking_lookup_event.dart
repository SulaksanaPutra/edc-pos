import 'package:equatable/equatable.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';

sealed class LuminaBookingLookupEvent extends Equatable {
  const LuminaBookingLookupEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class LuminaBookingLookupLoaded extends LuminaBookingLookupEvent {
  const LuminaBookingLookupLoaded();
}

final class LuminaBookingLookupStylistSelected extends LuminaBookingLookupEvent {
  const LuminaBookingLookupStylistSelected(this.stylist);

  final String? stylist;

  @override
  List<Object?> get props => <Object?>[stylist];
}

final class LuminaBookingLookupFreeCheckInConfirmed extends LuminaBookingLookupEvent {
  const LuminaBookingLookupFreeCheckInConfirmed(this.booking);

  final LuminaBooking booking;

  @override
  List<Object?> get props => <Object?>[booking];
}
