import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';
import 'package:pos/tenants/lumina/features/register/presentation/bloc/lumina_booking_lookup_event.dart';
import 'package:pos/tenants/lumina/features/register/presentation/bloc/lumina_booking_lookup_state.dart';
import 'package:pos/tenants/lumina/ports/lumina_booking_port.dart';

export 'package:pos/tenants/lumina/features/register/presentation/bloc/lumina_booking_lookup_event.dart';
export 'package:pos/tenants/lumina/features/register/presentation/bloc/lumina_booking_lookup_state.dart';

class LuminaBookingLookupBloc extends Bloc<LuminaBookingLookupEvent, LuminaBookingLookupState> {
  LuminaBookingLookupBloc({required LuminaBookingPort bookingPort})
    : _bookingPort = bookingPort,
      super(const LuminaBookingLookupState()) {
    on<LuminaBookingLookupLoaded>(_onLoaded);
    on<LuminaBookingLookupStylistSelected>(_onStylistSelected);
    on<LuminaBookingLookupCheckInRequested>(_onCheckInRequested);
  }

  final LuminaBookingPort _bookingPort;

  Future<void> _onLoaded(
    LuminaBookingLookupLoaded event,
    Emitter<LuminaBookingLookupState> emit,
  ) async {
    emit(
      state.copyWith(
        phase: LuminaBookingLookupPhase.loading,
        clearErrorMessage: true,
        clearCheckedInBooking: true,
      ),
    );
    final result = await _bookingPort.listTodayBookings();
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok<List<LuminaBooking>>(:final value):
        emit(
          state.copyWith(
            phase: LuminaBookingLookupPhase.loaded,
            bookings: value,
            clearErrorMessage: true,
          ),
        );
      case Err<List<LuminaBooking>>(:final error):
        emit(state.copyWith(phase: LuminaBookingLookupPhase.error, errorMessage: error.message));
    }
  }

  void _onStylistSelected(
    LuminaBookingLookupStylistSelected event,
    Emitter<LuminaBookingLookupState> emit,
  ) {
    emit(
      state.copyWith(selectedStylist: event.stylist, clearSelectedStylist: event.stylist == null),
    );
  }

  Future<void> _onCheckInRequested(
    LuminaBookingLookupCheckInRequested event,
    Emitter<LuminaBookingLookupState> emit,
  ) async {
    if (state.isBusy) {
      return;
    }
    emit(state.copyWith(phase: LuminaBookingLookupPhase.checkingIn, clearErrorMessage: true));
    final result = await _bookingPort.checkInBooking(booking: event.booking);
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok<LuminaBooking>(:final value):
        emit(
          state.copyWith(
            phase: LuminaBookingLookupPhase.checkedIn,
            checkedInBooking: value,
            clearErrorMessage: true,
          ),
        );
      case Err<LuminaBooking>(:final error):
        emit(state.copyWith(phase: LuminaBookingLookupPhase.error, errorMessage: error.message));
    }
  }
}
