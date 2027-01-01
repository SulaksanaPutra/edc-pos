import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/copy/strings/register_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/features/register/presentation/bloc/booking_lookup_state.dart';
import 'package:pos/features/register/presentation/widgets/booking_details_card.dart';

class BookingLookupResultPanel extends StatelessWidget {
  const BookingLookupResultPanel({
    required this.booking,
    required this.state,
    required this.onProceedToPayment,
    required this.onConfirmFreeCheckIn,
    required this.onScanAnother,
    required this.onDone,
    super.key,
  });

  final Booking booking;
  final BookingLookupState state;
  final VoidCallback onProceedToPayment;
  final VoidCallback onConfirmFreeCheckIn;
  final VoidCallback onScanAnother;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        BookingDetailsCard(booking: booking),
        SizedBox(height: Spacing.md),
        if (state.phase == BookingLookupPhase.checkedIn) ...<Widget>[
          PosCalloutBanner(
            key: const ValueKey<String>('booking-checked-in-banner'),
            tone: CalloutTone.success,
            title: context.strings.register.checkedIn,
            message: '${booking.guestName} · ${booking.bookingCode}',
            isLiveRegion: true,
          ),
          SizedBox(height: Spacing.md),
          PosPrimaryButton(
            key: const ValueKey<String>('booking-done-btn'),
            label: context.strings.common.done,
            onPressed: onDone,
          ),
        ] else if (booking.hasBalanceDue || booking.hasCredit) ...<Widget>[
          PosPrimaryButton(
            key: const ValueKey<String>('booking-proceed-payment-btn'),
            label: booking.hasCredit
                ? context.strings.register.addCreditToBill
                : context.strings.register.proceedToPayment,
            onPressed: onProceedToPayment,
          ),
          SizedBox(height: Spacing.sm),
          PosSecondaryButton(
            key: const ValueKey<String>('booking-scan-another-btn'),
            label: context.strings.register.scanAnother,
            onPressed: onScanAnother,
          ),
        ] else if (booking.isReadyForFreeCheckIn) ...<Widget>[
          PosPrimaryButton(
            key: const ValueKey<String>('booking-confirm-checkin-btn'),
            label: context.strings.register.confirmCheckIn,
            leadingIcon: LucideIcons.circleCheck,
            isLoading: state.phase == BookingLookupPhase.checkingIn,
            onPressed: state.isBusy ? null : onConfirmFreeCheckIn,
          ),
          SizedBox(height: Spacing.sm),
          PosSecondaryButton(
            key: const ValueKey<String>('booking-scan-another-btn'),
            label: context.strings.register.scanAnother,
            onPressed: state.isBusy ? null : onScanAnother,
          ),
        ] else ...<Widget>[
          PosCalloutBanner(
            key: const ValueKey<String>('booking-inactive-banner'),
            tone: booking.status == BookingStatus.checkedIn
                ? CalloutTone.info
                : CalloutTone.warning,
            title: _inactiveTitle(context.strings.register, booking.status),
            message: _inactiveMessage(context.strings.register, booking.status),
            isLiveRegion: true,
          ),
          SizedBox(height: Spacing.md),
          PosSecondaryButton(
            key: const ValueKey<String>('booking-scan-another-btn'),
            label: context.strings.register.scanAnother,
            onPressed: onScanAnother,
          ),
        ],
      ],
    );
  }

  static String _inactiveTitle(RegisterStrings strings, BookingStatus status) {
    return switch (status) {
      BookingStatus.checkedIn => strings.alreadyCheckedIn,
      BookingStatus.cancelled => strings.bookingCancelled,
      BookingStatus.expired => strings.bookingExpired,
      BookingStatus.pendingPayment ||
      BookingStatus.depositPaid ||
      BookingStatus.paid => strings.bookingUnavailable,
    };
  }

  static String _inactiveMessage(RegisterStrings strings, BookingStatus status) {
    return switch (status) {
      BookingStatus.checkedIn => strings.alreadyCheckedInMessage,
      BookingStatus.cancelled => strings.bookingCancelledMessage,
      BookingStatus.expired => strings.bookingExpiredMessage,
      BookingStatus.pendingPayment ||
      BookingStatus.depositPaid ||
      BookingStatus.paid => strings.askStaff,
    };
  }
}
