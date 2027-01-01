import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/domain/entities/reseller_sale.dart';
import 'package:pos/domain/enums/reseller_sale_status.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_amount_row.dart';

class ResellerSaleTile extends StatelessWidget {
  const ResellerSaleTile({required this.sale, super.key});

  final ResellerSale sale;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    final statusLabel = switch (sale.status) {
      ResellerSaleStatus.unpaid => strings.notPaidYet,
      ResellerSaleStatus.partlyPaid => strings.halfPaid,
      ResellerSaleStatus.paid => null,
      ResellerSaleStatus.partiallyRefunded => strings.partlyRefunded,
      ResellerSaleStatus.refunded => strings.refunded,
    };
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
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
          if (statusLabel != null) ...<Widget>[
            SizedBox(height: Spacing.sm),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: PosStatusPill(label: statusLabel, tone: StatusTone.warning),
            ),
          ],
        ],
      ),
    );
  }
}
