import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/booking_lookup_event.dart';
import 'package:pos/features/register/presentation/bloc/booking_lookup_state.dart';
import 'package:pos/ports/booking_port.dart';

export 'package:pos/features/register/presentation/bloc/booking_lookup_event.dart';
export 'package:pos/features/register/presentation/bloc/booking_lookup_state.dart';

class BookingLookupBloc extends Bloc<BookingLookupEvent, BookingLookupState> {
  BookingLookupBloc({
    required BookingPort bookingPort,
    required this.terminalId,
    this.refreshInterval = const Duration(seconds: 60),
  }) : _bookingPort = bookingPort,
       super(const BookingLookupState()) {
    on<BookingLookupSessionStarted>(_onSessionStarted);
    on<BookingLookupSessionClaimed>(_onSessionClaimed);
    on<BookingLookupCodeSubmitted>(_onCodeSubmitted);
    on<BookingLookupFreeCheckInConfirmed>(_onFreeCheckInConfirmed);
    on<BookingLookupResetRequested>(_onResetRequested);
  }

  final BookingPort _bookingPort;
  final String terminalId;
  final Duration refreshInterval;
  StreamSubscription<Booking>? _sessionSubscription;
  Timer? _refreshTimer;

  Future<void> _onSessionStarted(
    BookingLookupSessionStarted event,
    Emitter<BookingLookupState> emit,
  ) async {
    if (state.booking != null) {
      return;
    }
    if (state.phase == BookingLookupPhase.loading) {
      _startRefreshTimer(refreshInterval);
      return;
    }
    await _startSession(emit);
  }

  Future<void> _onResetRequested(
    BookingLookupResetRequested event,
    Emitter<BookingLookupState> emit,
  ) async {
    await _startSession(emit);
  }

  Future<void> _startSession(Emitter<BookingLookupState> emit) async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    unawaited(_sessionSubscription?.cancel());
    _sessionSubscription = null;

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

    _sessionSubscription = _bookingPort.watchCheckInSession(sessionId: session.sessionId).listen((
      booking,
    ) {
      if (isClosed) {
        return;
      }
      add(BookingLookupSessionClaimed(booking));
    });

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
    _startRefreshTimer(delay);
  }

  void _startRefreshTimer(Duration delay) {
    _refreshTimer?.cancel();
    _refreshTimer = Timer(delay, () {
      if (isClosed || state.booking != null) {
        return;
      }
      add(const BookingLookupSessionStarted());
    });
  }

  void _onSessionClaimed(BookingLookupSessionClaimed event, Emitter<BookingLookupState> emit) {
    final booking = event.booking;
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

  Future<void> _onCodeSubmitted(
    BookingLookupCodeSubmitted event,
    Emitter<BookingLookupState> emit,
  ) async {
    final trimmed = event.rawCode.trim();
    if (trimmed.isEmpty) {
      emit(
        state.copyWith(
          phase: BookingLookupPhase.error,
          clearBooking: true,
          errorMessage: const Notice(NoticeCode.bookingCodeRequired),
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
      case Ok(:final value):
        _refreshTimer?.cancel();
        _refreshTimer = null;
        unawaited(_sessionSubscription?.cancel());
        _sessionSubscription = null;
        emit(
          state.copyWith(phase: BookingLookupPhase.found, booking: value, clearErrorMessage: true),
        );
      case Err(:final error):
        emit(
          state.copyWith(
            phase: BookingLookupPhase.error,
            clearBooking: true,
            errorMessage: Notice.fromError(error),
          ),
        );
    }
  }

  Future<void> _onFreeCheckInConfirmed(
    BookingLookupFreeCheckInConfirmed event,
    Emitter<BookingLookupState> emit,
  ) async {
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
      case Ok(:final value):
        _refreshTimer?.cancel();
        _refreshTimer = null;
        unawaited(_sessionSubscription?.cancel());
        _sessionSubscription = null;
        emit(
          state.copyWith(
            phase: BookingLookupPhase.checkedIn,
            booking: value,
            clearSession: true,
            clearErrorMessage: true,
          ),
        );
      case Err(:final error):
        emit(
          state.copyWith(phase: BookingLookupPhase.error, errorMessage: Notice.fromError(error)),
        );
    }
  }

  @override
  Future<void> close() async {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    await _sessionSubscription?.cancel();
    return super.close();
  }
}
