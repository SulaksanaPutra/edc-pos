import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/reseller_sale.dart';
import 'package:pos/domain/enums/reseller_sale_status.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_amount_row.dart';

class ResellerSaleCard extends StatelessWidget {
  const ResellerSaleCard({required this.sale, super.key});

  final ResellerSale sale;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final statusLabel = switch (sale.status) {
      ResellerSaleStatus.unpaid => strings.notPaidYet,
      ResellerSaleStatus.partlyPaid => strings.partlyPaid,
      ResellerSaleStatus.paid => strings.fullyPaid,
      ResellerSaleStatus.partiallyRefunded => strings.partlyRefunded,
      ResellerSaleStatus.refunded => strings.refunded,
    };
    final secondaryStyle = PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant);
    return PosSurfaceCard(
      padding: EdgeInsets.all(Spacing.md),
      borderRadius: Radii.controlRadius,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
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
          SizedBox(height: Spacing.xxs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(child: Text(sale.scheduledTimeLabel, style: secondaryStyle)),
              SizedBox(width: Spacing.sm),
              Text(statusLabel, style: secondaryStyle),
            ],
          ),
          SizedBox(height: Spacing.xxs),
          Text(
            sale.bookingCode,
            style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
          ),
          SizedBox(height: Spacing.sm),
          Divider(height: 1, color: PosColors.outlineVariant),
          SizedBox(height: Spacing.sm),
          if (sale.paidAmountMinor.isPositive && sale.paidAmountMinor < sale.amountMinor)
            ResellerAmountRow(
              key: const ValueKey<String>('reseller-paid-so-far'),
              label: strings.paidSoFar,
              amountMinor: sale.paidAmountMinor.minor,
            ),
          ResellerAmountRow(label: strings.commission, amountMinor: sale.commissionMinor.minor),
          if (sale.commissionPendingMinor.isPositive)
            ResellerAmountRow(
              key: const ValueKey<String>('reseller-commission-pending'),
              label: strings.commissionPending,
              amountMinor: sale.commissionPendingMinor.minor,
            ),
          if (sale.commissionReversedMinor.isPositive)
            ResellerAmountRow(
              key: const ValueKey<String>('reseller-commission-reversed'),
              label: strings.commissionReversed,
              amountMinor: sale.commissionReversedMinor.minor,
              color: PosColors.error,
            ),
        ],
      ),
    );
  }
}
