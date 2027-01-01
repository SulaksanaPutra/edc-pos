import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/domain/entities/booking.dart';

class BookingDetailsCard extends StatelessWidget {
  const BookingDetailsCard({required this.booking, super.key});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    return PosInsetContainer(
      key: const ValueKey<String>('booking-details-card'),
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                booking.guestName,
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (booking.notes case final String note when note.trim().isNotEmpty) ...<Widget>[
                SizedBox(height: Spacing.xxs),
                Text(
                  note,
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
          SizedBox(height: Spacing.sm),
          Divider(height: 1, color: PosColors.outlineVariant),
          SizedBox(height: Spacing.sm),
          _MetaRow(label: context.strings.register.bookingCode, value: booking.bookingCode),
          if (booking.scheduledTimeLabel case final String timeLabel) ...<Widget>[
            SizedBox(height: Spacing.xs),
            _MetaRow(label: context.strings.register.arrivalTime, value: timeLabel),
          ],
          if (booking.hasCredit) ...<Widget>[
            SizedBox(height: Spacing.sm),
            Divider(height: 1, color: PosColors.outlineVariant),
            SizedBox(height: Spacing.sm),
            _AmountRow(
              label: context.strings.register.bookingCredit,
              amountMinor: booking.availableForBillMinor.minor,
              emphasize: true,
            ),
          ] else if (booking.totalAmountMinor.isPositive) ...<Widget>[
            SizedBox(height: Spacing.sm),
            Divider(height: 1, color: PosColors.outlineVariant),
            SizedBox(height: Spacing.sm),
            _AmountRow(
              label: context.strings.common.total,
              amountMinor: booking.totalAmountMinor.minor,
            ),
            if (booking.paidAmountMinor.isPositive) ...<Widget>[
              SizedBox(height: Spacing.xs),
              _AmountRow(
                label: context.strings.register.depositPaid,
                amountMinor: booking.paidAmountMinor.minor,
              ),
            ],
            SizedBox(height: Spacing.xs),
            _AmountRow(
              label: context.strings.register.balanceDue,
              amountMinor: booking.remainingBalanceMinor.minor,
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
        PosCurrencyText(
          amountMinor: amountMinor,
          style: emphasize
              ? PosTypography.titleMd.copyWith(color: PosColors.primary)
              : PosTypography.bodyMd.copyWith(color: PosColors.onSurface),
        ),
      ],
    );
  }
}
