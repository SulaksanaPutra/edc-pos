import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_event.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_state.dart';

export 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_event.dart';
export 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_state.dart';

class ResellerBookingFormBloc extends Bloc<ResellerBookingFormEvent, ResellerBookingFormState> {
  ResellerBookingFormBloc({required DualClock clock, required ResellerBookingDraft initialDraft})
    : _clock = clock,
      super(ResellerBookingFormState.checked(initialDraft, nowServerMs: clock.serverSyncedMs)) {
    on<ResellerBookingFormNameChanged>(
      (event, emit) => emit(_checked(state.draft.copyWith(guestName: event.guestName))),
    );
    on<ResellerBookingFormDaySelected>(
      (event, emit) => emit(_checked(state.draft.copyWith(day: event.day))),
    );
    on<ResellerBookingFormTimeSelected>(
      (event, emit) => emit(_checked(state.draft.copyWith(minuteOfDay: event.minuteOfDay))),
    );
    on<ResellerBookingFormNoteChanged>(
      (event, emit) => emit(_checked(state.draft.copyWith(note: event.note))),
    );
    on<ResellerBookingFormSubmitted>(
      (event, emit) => emit(_checked(state.draft, isSubmitted: true)),
    );
  }

  final DualClock _clock;

  DateTime get today {
    final now = DateTime.fromMillisecondsSinceEpoch(_clock.serverSyncedMs);
    return DateTime(now.year, now.month, now.day);
  }

  ResellerBookingFormState _checked(ResellerBookingDraft draft, {bool isSubmitted = false}) =>
      ResellerBookingFormState.checked(
        draft,
        nowServerMs: _clock.serverSyncedMs,
        isSubmitted: isSubmitted,
      );
}
