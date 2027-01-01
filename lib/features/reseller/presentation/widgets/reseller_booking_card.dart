import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_state.dart';

class ResellerBookingCard extends StatelessWidget {
  const ResellerBookingCard({
    required this.request,
    required this.state,
    required this.onRetry,
    super.key,
  });

  final ResellerBookingRequest request;
  final ResellerBookingState state;
  final VoidCallback onRetry;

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
            request.guestName,
            textAlign: TextAlign.center,
            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
          ),
          SizedBox(height: Spacing.xs),
          Text(
            request.scheduledTimeLabel,
            textAlign: TextAlign.center,
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
