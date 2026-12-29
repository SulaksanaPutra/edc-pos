import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/features/pos_register/presentation/bloc/booking_lookup_state.dart';
import 'package:pos/ports/booking_port.dart';

class BookingLookupCubit extends Cubit<BookingLookupState> {
  BookingLookupCubit({
    required BookingPort bookingPort,
    this.terminalId = 'POS-TERM-01',
    this.refreshInterval = const Duration(seconds: 60),
  }) : _bookingPort = bookingPort,
       super(const BookingLookupState());

  final BookingPort _bookingPort;
  final String terminalId;
  final Duration refreshInterval;
  StreamSubscription<Booking>? _sessionSubscription;
  Timer? _refreshTimer;

  Future<void> startSession() async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    await _sessionSubscription?.cancel();
    _sessionSubscription = null;
    if (isClosed) {
      return;
    }

    emit(
      state.copyWith(
        phase: BookingLookupPhase.idle,
        isCreatingSession: true,
        clearSession: true,
        clearBooking: true,
        clearErrorMessage: true,
      ),
    );

    final session = await _bookingPort.createCheckInSession(terminalId: terminalId);
    if (isClosed) {
      return;
    }

    emit(state.copyWith(session: session, isCreatingSession: false));

    _sessionSubscription = _bookingPort
        .watchCheckInSession(sessionId: session.sessionId)
        .listen(_onSessionClaimed);

    _scheduleAutoRefresh(
      issuedAtServerMs: session.issuedAtServerMs,
      expiresAtServerMs: session.expiresAtServerMs,
    );
  }

  void _scheduleAutoRefresh({required int issuedAtServerMs, required int expiresAtServerMs}) {
    _refreshTimer?.cancel();
    if (refreshInterval <= Duration.zero) {
      return;
    }
    var delay = refreshInterval;
    if (issuedAtServerMs > 0 && expiresAtServerMs > issuedAtServerMs) {
      final ttl = Duration(milliseconds: expiresAtServerMs - issuedAtServerMs);
      if (ttl < delay) {
        delay = ttl;
      }
    }
    _refreshTimer = Timer(delay, () {
      if (isClosed || state.booking != null) {
        return;
      }
      unawaited(startSession());
    });
  }

  void _onSessionClaimed(Booking booking) {
    if (isClosed) {
      return;
    }
    _refreshTimer?.cancel();
    _refreshTimer = null;
    unawaited(_sessionSubscription?.cancel());
    _sessionSubscription = null;
    emit(
      state.copyWith(
        phase: BookingLookupPhase.found,
        booking: booking,
        lastQueriedCode: booking.bookingCode,
        clearErrorMessage: true,
      ),
    );
  }

  Future<void> lookupCode(String rawCode) async {
    final trimmed = rawCode.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          phase: BookingLookupPhase.error,
          clearBooking: true,
          errorMessage: 'Enter a booking code or scan the QR with your phone.',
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
        _refreshTimer?.cancel();
        _refreshTimer = null;
        unawaited(_sessionSubscription?.cancel());
        _sessionSubscription = null;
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
        _refreshTimer?.cancel();
        _refreshTimer = null;
        unawaited(_sessionSubscription?.cancel());
        _sessionSubscription = null;
        emit(
          state.copyWith(
            phase: BookingLookupPhase.checkedIn,
            booking: booking,
            clearSession: true,
            clearErrorMessage: true,
          ),
        );
      case BookingCheckInFailure(:final message):
        emit(state.copyWith(phase: BookingLookupPhase.error, errorMessage: message));
    }
  }

  Future<void> reset() async {
    await startSession();
  }

  @override
  Future<void> close() async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    await _sessionSubscription?.cancel();
    return super.close();
  }
}
