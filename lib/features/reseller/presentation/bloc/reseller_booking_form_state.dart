import 'package:equatable/equatable.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';

final class ResellerBookingFormState extends Equatable {
  const ResellerBookingFormState({
    required this.draft,
    this.isTimePast = false,
    this.canContinue = false,
    this.isConfirmed = false,
  });

  factory ResellerBookingFormState.checked(
    ResellerBookingDraft draft, {
    required int nowServerMs,
    bool isSubmitted = false,
  }) {
    final isReady = draft.isReadyAt(nowServerMs);
    return ResellerBookingFormState(
      draft: draft,
      isTimePast: draft.isPastAt(nowServerMs),
      canContinue: isReady,
      isConfirmed: isReady && isSubmitted,
    );
  }

  final ResellerBookingDraft draft;
  final bool isTimePast;
  final bool canContinue;
  final bool isConfirmed;

  @override
  List<Object?> get props => <Object?>[draft, isTimePast, canContinue, isConfirmed];
}
