import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/reseller_sale.dart';
import 'package:pos/domain/enums/reseller_sale_status.dart';

class ResellerSaleTile extends StatelessWidget {
  const ResellerSaleTile({required this.sale, super.key});

  final ResellerSale sale;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final refundLabel = switch (sale.status) {
      ResellerSaleStatus.paid => null,
      ResellerSaleStatus.partiallyRefunded => strings.partlyRefunded,
      ResellerSaleStatus.refunded => strings.refunded,
    };
    return PosSurfaceCard(
      padding: EdgeInsets.all(Spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Text(
                  sale.guestName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                ),
              ),
              SizedBox(width: Spacing.sm),
              PosCurrencyText(
                amountMinor: sale.amountMinor.minor,
                style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
              ),
            ],
          ),
          SizedBox(height: Spacing.xs),
          Text(
            sale.scheduledTimeLabel,
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          Text(
            sale.bookingCode,
            style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
          ),
          SizedBox(height: Spacing.sm),
          _AmountRow(label: strings.commission, amountMinor: sale.commissionMinor.minor),
          if (sale.commissionReversedMinor.isPositive)
            _AmountRow(
              key: const ValueKey<String>('reseller-commission-reversed'),
              label: strings.commissionReversed,
              amountMinor: sale.commissionReversedMinor.minor,
              color: PosColors.error,
            ),
          if (refundLabel != null) ...<Widget>[
            SizedBox(height: Spacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: PosStatusPill(label: refundLabel, tone: StatusTone.warning),
            ),
          ],
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.amountMinor, this.color, super.key});

  final String label;
  final int amountMinor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final style = PosTypography.labelMd.copyWith(color: color ?? PosColors.onSurfaceVariant);
    return Row(
      children: <Widget>[
        Expanded(child: Text(label, style: style)),
        SizedBox(width: Spacing.sm),
        PosCurrencyText(amountMinor: amountMinor, style: style),
      ],
    );
  }
}
