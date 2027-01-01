import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';

final class ResellerBookingFormState extends Equatable {
  const ResellerBookingFormState({
    required this.draft,
    this.isTimePast = false,
    this.canContinue = false,
    this.isConfirmed = false,
    this.isCreating = false,
    this.createdBooking,
    this.errorNotice,
  });

  factory ResellerBookingFormState.checked(
    ResellerBookingDraft draft, {
    required int nowServerMs,
    required Money total,
    bool isConfirmed = false,
    bool isCreating = false,
    Booking? createdBooking,
    Notice? errorNotice,
  }) {
    final isReady = draft.isReadyAt(nowServerMs, total: total);
    return ResellerBookingFormState(
      draft: draft,
      isTimePast: draft.isPastAt(nowServerMs),
      canContinue: isReady && !isCreating,
      isConfirmed: isConfirmed,
      isCreating: isCreating,
      createdBooking: createdBooking,
      errorNotice: errorNotice,
    );
  }

  final ResellerBookingDraft draft;
  final bool isTimePast;
  final bool canContinue;
  final bool isConfirmed;
  final bool isCreating;
  final Booking? createdBooking;
  final Notice? errorNotice;

  @override
  List<Object?> get props => <Object?>[
    draft,
    isTimePast,
    canContinue,
    isConfirmed,
    isCreating,
    createdBooking,
    errorNotice,
  ];
}
