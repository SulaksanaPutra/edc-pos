import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_event.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_state.dart';

export 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_event.dart';
export 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_state.dart';

typedef UnpaidBookingCreator = Future<Result<Booking>> Function(ResellerBookingDraft draft);

class ResellerBookingFormBloc extends Bloc<ResellerBookingFormEvent, ResellerBookingFormState> {
  ResellerBookingFormBloc({
    required DualClock clock,
    required ResellerBookingDraft initialDraft,
    required this.totalMinor,
    required UnpaidBookingCreator createUnpaidBooking,
    this.canPayLater = true,
  }) : _clock = clock,
       _createUnpaidBooking = createUnpaidBooking,
       super(
         ResellerBookingFormState.checked(
           canPayLater
               ? initialDraft
               : initialDraft.copyWith(paymentPlan: ResellerPaymentPlan.full),
           nowServerMs: clock.serverSyncedMs,
         ),
       ) {
    on<ResellerBookingFormNameChanged>(
      (event, emit) => _change(emit, state.draft.copyWith(guestName: event.guestName)),
    );
    on<ResellerBookingFormDaySelected>(
      (event, emit) => _change(emit, state.draft.copyWith(day: event.day)),
    );
    on<ResellerBookingFormTimeSelected>(
      (event, emit) => _change(emit, state.draft.copyWith(minuteOfDay: event.minuteOfDay)),
    );
    on<ResellerBookingFormNoteChanged>(
      (event, emit) => _change(emit, state.draft.copyWith(note: event.note)),
    );
    on<ResellerBookingFormPlanSelected>((event, emit) {
      if (canPayLater) {
        _change(emit, state.draft.copyWith(paymentPlan: event.plan));
      }
    });
    on<ResellerBookingFormSubmitted>(_onSubmitted);
  }

  final DualClock _clock;
  final UnpaidBookingCreator _createUnpaidBooking;
  final Money totalMinor;
  final bool canPayLater;

  DateTime get today {
    final now = DateTime.fromMillisecondsSinceEpoch(_clock.serverSyncedMs);
    return DateTime(now.year, now.month, now.day);
  }

  void _change(Emitter<ResellerBookingFormState> emit, ResellerBookingDraft draft) {
    if (!state.isCreating) {
      emit(ResellerBookingFormState.checked(draft, nowServerMs: _clock.serverSyncedMs));
    }
  }

  Future<void> _onSubmitted(
    ResellerBookingFormSubmitted event,
    Emitter<ResellerBookingFormState> emit,
  ) async {
    final draft = state.draft;
    final nowServerMs = _clock.serverSyncedMs;
    if (state.isCreating || state.isConfirmed) {
      return;
    }
    if (!draft.isReadyAt(nowServerMs)) {
      emit(ResellerBookingFormState.checked(draft, nowServerMs: nowServerMs));
      return;
    }
    if (draft.paymentPlan != ResellerPaymentPlan.atCheckIn) {
      emit(ResellerBookingFormState.checked(draft, nowServerMs: nowServerMs, isConfirmed: true));
      return;
    }
    emit(ResellerBookingFormState.checked(draft, nowServerMs: nowServerMs, isCreating: true));
    final result = await _createUnpaidBooking(draft);
    if (isClosed) {
      return;
    }
    emit(switch (result) {
      Ok(:final value) => ResellerBookingFormState.checked(
        draft,
        nowServerMs: _clock.serverSyncedMs,
        isConfirmed: true,
        createdBooking: value,
      ),
      Err(:final error) => ResellerBookingFormState.checked(
        draft,
        nowServerMs: _clock.serverSyncedMs,
        errorNotice: Notice.fromError(error),
      ),
    });
  }
}
