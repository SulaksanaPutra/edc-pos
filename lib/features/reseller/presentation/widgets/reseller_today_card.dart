import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/reseller_sales_summary.dart';

class ResellerTodayCard extends StatelessWidget {
  const ResellerTodayCard({required this.summary, super.key});

  final ResellerSalesSummary summary;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.reseller;
    return PosSurfaceCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: _TodayAmount(
              key: const ValueKey<String>('reseller-today-sales'),
              label: strings.todaySales,
              amountMinor: summary.todaySalesMinor.minor,
            ),
          ),
          SizedBox(width: Spacing.md),
          Expanded(
            child: _TodayAmount(
              key: const ValueKey<String>('reseller-today-commission'),
              label: strings.todayCommission,
              amountMinor: summary.todayCommissionMinor.minor,
            ),
          ),
        ],
      ),
    );
  }
}

class _TodayAmount extends StatelessWidget {
  const _TodayAmount({required this.label, required this.amountMinor, super.key});

  final String label;
  final int amountMinor;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[
      Text(label, style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant)),
      SizedBox(height: Spacing.xs),
      FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: PosCurrencyText(
          amountMinor: amountMinor,
          style: PosTypography.headlineLg.copyWith(color: PosColors.onSurface),
        ),
      ),
    ],
  );
}
