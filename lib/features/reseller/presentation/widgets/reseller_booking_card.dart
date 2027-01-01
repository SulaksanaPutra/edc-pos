import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_state.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_amount_row.dart';

class ResellerBookingCard extends StatelessWidget {
  const ResellerBookingCard({
    required this.guestName,
    required this.scheduledTimeLabel,
    required this.state,
    super.key,
    this.onRetry,
  });

  final String guestName;
  final String scheduledTimeLabel;
  final ResellerBookingState state;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final booking = state.booking;
    final errorNotice = state.errorNotice;
    return PosInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            strings.bookingCode,
            textAlign: TextAlign.center,
            style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          SizedBox(height: Spacing.xs),
          if (booking != null)
            SelectableText(
              booking.bookingCode,
              key: const ValueKey<String>('reseller-booking-code'),
              textAlign: TextAlign.center,
              style: PosTypography.headlineLg.copyWith(color: PosColors.onSurface),
            )
          else if (errorNotice != null) ...<Widget>[
            PosCalloutBanner(
              key: const ValueKey<String>('reseller-booking-not-created'),
              tone: CalloutTone.warning,
              title: context.strings.notices.text(errorNotice),
              isLiveRegion: true,
            ),
            SizedBox(height: Spacing.sm),
            PosSecondaryButton(
              key: const ValueKey<String>('reseller-booking-retry'),
              label: context.strings.common.tryAgain,
              onPressed: onRetry,
            ),
          ] else
            Text(
              strings.creatingBooking,
              key: const ValueKey<String>('reseller-booking-creating'),
              textAlign: TextAlign.center,
              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
            ),
          SizedBox(height: Spacing.md),
          Text(
            guestName,
            textAlign: TextAlign.center,
            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
          ),
          SizedBox(height: Spacing.xs),
          Text(
            scheduledTimeLabel,
            textAlign: TextAlign.center,
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          if (booking != null && booking.hasBalanceDue) ...<Widget>[
            SizedBox(height: Spacing.md),
            ResellerAmountRow(
              key: const ValueKey<String>('reseller-balance-due'),
              label: strings.payAtCheckIn,
              amountMinor: booking.remainingBalanceMinor.minor,
              color: PosColors.onSurface,
            ),
          ],
        ],
      ),
    );
  }
}
