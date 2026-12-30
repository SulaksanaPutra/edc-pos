import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';

class OrderLineSummaryRow extends StatelessWidget {
  const OrderLineSummaryRow({
    required this.name,
    required this.unitPriceMinor,
    required this.quantity,
    required this.lineTotalMinor,
    this.customNote,
    super.key,
  });

  final String name;
  final int unitPriceMinor;
  final int quantity;
  final int lineTotalMinor;
  final String? customNote;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: PosTypography.labelLg,
                ),
                const SizedBox(height: Spacing.xs),
                PosCurrencyText(
                  amountMinor: unitPriceMinor,
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          Text(
            '$quantity×',
            style: PosTypography.labelLg.copyWith(
              color: PosColors.onSurfaceVariant,
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          SizedBox(
            width: 112,
            child: Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: PosCurrencyText(
                  amountMinor: lineTotalMinor,
                  textAlign: TextAlign.end,
                  style: PosTypography.labelLg,
                  maxLines: 1,
                  softWrap: false,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
