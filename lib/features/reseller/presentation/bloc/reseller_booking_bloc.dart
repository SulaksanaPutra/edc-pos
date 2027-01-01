import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_event.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_state.dart';
import 'package:pos/ports/reseller_booking_port.dart';

export 'package:pos/features/reseller/presentation/bloc/reseller_booking_event.dart';
export 'package:pos/features/reseller/presentation/bloc/reseller_booking_state.dart';

class ResellerBookingBloc extends Bloc<ResellerBookingEvent, ResellerBookingState> {
  ResellerBookingBloc({
    required ResellerBookingPort bookingPort,
    required String orderId,
    Duration retryInterval = const Duration(seconds: 10),
  }) : _bookingPort = bookingPort,
       _orderId = orderId,
       _retryInterval = retryInterval,
       super(const ResellerBookingState()) {
    on<ResellerBookingCreationRequested>(_onCreationRequested);
  }

  final ResellerBookingPort _bookingPort;
  final String _orderId;
  final Duration _retryInterval;
  Timer? _retryTimer;

  Future<void> _onCreationRequested(
    ResellerBookingCreationRequested event,
    Emitter<ResellerBookingState> emit,
  ) async {
    if (isClosed || state.isCreating || state.booking != null) {
      return;
    }
    _retryTimer?.cancel();
    emit(const ResellerBookingState(isCreating: true));
    final result = await _bookingPort.createBooking(_orderId);
    if (isClosed) {
      return;
    }
    switch (result) {
      case Ok(:final value):
        emit(ResellerBookingState(booking: value));
      case Err(:final error):
        emit(ResellerBookingState(errorNotice: Notice.fromError(error)));
        _retryTimer = Timer(_retryInterval, _retry);
    }
  }

  void _retry() {
    if (!isClosed) {
      add(const ResellerBookingCreationRequested());
    }
  }

  @override
  Future<void> close() {
    _retryTimer?.cancel();
    return super.close();
  }
}
