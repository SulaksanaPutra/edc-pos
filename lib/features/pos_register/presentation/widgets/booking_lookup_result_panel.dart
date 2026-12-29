import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/entities/venue_booking.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/features/pos_register/presentation/bloc/booking_lookup_state.dart';
import 'package:pos/features/pos_register/presentation/widgets/booking_details_card.dart';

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

  final VenueBooking booking;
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
        const SizedBox(height: Spacing.md),
        if (state.phase == BookingLookupPhase.checkedIn) ...<Widget>[
          CalloutBanner(
            key: const ValueKey<String>('booking-checked-in-banner'),
            tone: CalloutTone.success,
            title: 'Checked In',
            message: '${booking.guestName} · ${booking.tableLabel} (${booking.partySize} guests)',
            isLiveRegion: true,
          ),
          const SizedBox(height: Spacing.md),
          PrimaryButton(
            key: const ValueKey<String>('booking-done-btn'),
            label: 'Done',
            onPressed: onDone,
          ),
        ] else if (booking.hasBalanceDue) ...<Widget>[
          PrimaryButton(
            key: const ValueKey<String>('booking-proceed-payment-btn'),
            label: 'Proceed to Payment',
            leadingIcon: LucideIcons.creditCard,
            onPressed: onProceedToPayment,
          ),
          const SizedBox(height: Spacing.sm),
          SecondaryButton(
            key: const ValueKey<String>('booking-scan-another-btn'),
            label: 'Scan Another Code',
            onPressed: onScanAnother,
          ),
        ] else if (booking.isReadyForFreeCheckIn) ...<Widget>[
          PrimaryButton(
            key: const ValueKey<String>('booking-confirm-checkin-btn'),
            label: 'Confirm Check-In',
            leadingIcon: LucideIcons.circleCheck,
            isLoading: state.phase == BookingLookupPhase.checkingIn,
            onPressed: state.isBusy ? null : onConfirmFreeCheckIn,
          ),
          const SizedBox(height: Spacing.sm),
          SecondaryButton(
            key: const ValueKey<String>('booking-scan-another-btn'),
            label: 'Scan Another Code',
            onPressed: state.isBusy ? null : onScanAnother,
          ),
        ] else ...<Widget>[
          CalloutBanner(
            key: const ValueKey<String>('booking-inactive-banner'),
            tone: booking.status == BookingStatus.checkedIn
                ? CalloutTone.info
                : CalloutTone.warning,
            title: _inactiveTitle(booking.status),
            message: _inactiveMessage(booking.status),
            isLiveRegion: true,
          ),
          const SizedBox(height: Spacing.md),
          SecondaryButton(
            key: const ValueKey<String>('booking-scan-another-btn'),
            label: 'Scan Another Code',
            onPressed: onScanAnother,
          ),
        ],
      ],
    );
  }

  static String _inactiveTitle(BookingStatus status) {
    return switch (status) {
      BookingStatus.checkedIn => 'Already Checked In',
      BookingStatus.cancelled => 'Booking Cancelled',
      BookingStatus.expired => 'Booking Expired',
      BookingStatus.pendingPayment ||
      BookingStatus.depositPaid ||
      BookingStatus.paid => 'Booking Unavailable',
    };
  }

  static String _inactiveMessage(BookingStatus status) {
    return switch (status) {
      BookingStatus.checkedIn => 'This pass has already been redeemed at the door.',
      BookingStatus.cancelled => 'This booking was cancelled and cannot be redeemed.',
      BookingStatus.expired => 'This booking has expired. Please ask staff for assistance.',
      BookingStatus.pendingPayment ||
      BookingStatus.depositPaid ||
      BookingStatus.paid => 'Please ask staff for assistance.',
    };
  }
}
