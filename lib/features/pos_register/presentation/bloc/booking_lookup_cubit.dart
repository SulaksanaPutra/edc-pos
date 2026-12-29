import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/booking_lookup_state.dart';
import 'package:pos/ports/booking_port.dart';

class BookingLookupCubit extends Cubit<BookingLookupState> {
  BookingLookupCubit({required BookingPort bookingPort})
    : _bookingPort = bookingPort,
      super(const BookingLookupState());

  final BookingPort _bookingPort;

  Future<void> lookupCode(String rawCode) async {
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          phase: BookingLookupPhase.error,
          clearBooking: true,
          errorMessage: 'Enter a booking code or scan a QR pass.',
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        phase: BookingLookupPhase.loading,
        lastQueriedCode: trimmed,
        clearErrorMessage: true,
      ),
    );

    final result = await _bookingPort.lookupBooking(code: trimmed);
    if (isClosed) {
      return;
    }

    switch (result) {
      case BookingLookupSuccess(:final booking):
        emit(
          state.copyWith(
            phase: BookingLookupPhase.found,
            booking: booking,
            clearErrorMessage: true,
          ),
        );
      case BookingLookupFailure(:final message):
        emit(
          state.copyWith(
            phase: BookingLookupPhase.error,
            clearBooking: true,
            errorMessage: message,
          ),
        );
    }
  }

  Future<void> confirmFreeCheckIn() async {
    final booking = state.booking;
    if (booking == null || !booking.isReadyForFreeCheckIn) {
      return;
    }

    emit(state.copyWith(phase: BookingLookupPhase.checkingIn, clearErrorMessage: true));

    final result = await _bookingPort.confirmCheckIn(bookingCode: booking.bookingCode);
    if (isClosed) {
      return;
    }

    switch (result) {
      case BookingCheckInSuccess(:final booking):
        emit(
          state.copyWith(
            phase: BookingLookupPhase.checkedIn,
            booking: booking,
            clearErrorMessage: true,
          ),
        );
      case BookingCheckInFailure(:final message):
        emit(state.copyWith(phase: BookingLookupPhase.error, errorMessage: message));
    }
  }

  void reset() {
    emit(const BookingLookupState());
  }
}
