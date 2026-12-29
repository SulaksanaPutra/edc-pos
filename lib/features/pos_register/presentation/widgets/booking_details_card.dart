import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/status_pill.dart';
import 'package:pos/domain/entities/venue_booking.dart';
import 'package:pos/domain/enums/booking_status.dart';

class BookingDetailsCard extends StatelessWidget {
  const BookingDetailsCard({required this.booking, super.key});

  final VenueBooking booking;

  StatusTone _statusTone(BookingStatus status) {
    return switch (status) {
      BookingStatus.paid || BookingStatus.checkedIn => StatusTone.ready,
      BookingStatus.depositPaid || BookingStatus.pendingPayment => StatusTone.warning,
      BookingStatus.cancelled || BookingStatus.expired => StatusTone.critical,
    };
  }

  String _statusLabel(BookingStatus status) {
    return switch (status) {
      BookingStatus.pendingPayment => 'Pay at Door',
      BookingStatus.depositPaid => 'Deposit Paid',
      BookingStatus.paid => 'Paid',
      BookingStatus.checkedIn => 'Checked In',
      BookingStatus.cancelled => 'Cancelled',
      BookingStatus.expired => 'Expired',
    };
  }

  @override
  Widget build(BuildContext context) {
    return InsetContainer(
      key: const ValueKey<String>('booking-details-card'),
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      booking.guestName,
                      style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: Spacing.xxs),
                    Text(
                      '${booking.tableLabel} · ${booking.partySize} guests',
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              StatusPill(label: _statusLabel(booking.status), tone: _statusTone(booking.status)),
            ],
          ),
          const SizedBox(height: Spacing.sm),
          const Divider(height: 1, color: PosColors.outlineVariant),
          const SizedBox(height: Spacing.sm),
          _MetaRow(label: 'Booking Code', value: booking.bookingCode),
          if (booking.scheduledTimeLabel case final String timeLabel) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            _MetaRow(label: 'Arrival Time', value: timeLabel),
          ],
          if (booking.affiliateName case final String affiliate) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            _MetaRow(label: 'Referred By', value: affiliate),
          ],
          if (booking.totalAmountMinor > 0) ...<Widget>[
            const SizedBox(height: Spacing.sm),
            const Divider(height: 1, color: PosColors.outlineVariant),
            const SizedBox(height: Spacing.sm),
            _AmountRow(label: 'Table Total', amountMinor: booking.totalAmountMinor),
            if (booking.paidAmountMinor > 0) ...<Widget>[
              const SizedBox(height: Spacing.xs),
              _AmountRow(label: 'Deposit Paid', amountMinor: booking.paidAmountMinor),
            ],
            const SizedBox(height: Spacing.xs),
            _AmountRow(
              label: 'Balance Due',
              amountMinor: booking.remainingBalanceMinor,
              emphasize: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(label, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant)),
        const Spacer(),
        Text(value, style: PosTypography.labelLg.copyWith(color: PosColors.onSurface)),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.amountMinor, this.emphasize = false});

  final String label;
  final int amountMinor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(
          label,
          style: emphasize
              ? PosTypography.titleMd.copyWith(color: PosColors.onSurface)
              : PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
        ),
        const Spacer(),
        CurrencyText(
          amountMinor: amountMinor,
          style: emphasize
              ? PosTypography.titleMd.copyWith(color: PosColors.primary)
              : PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
        ),
      ],
    );
  }
}
