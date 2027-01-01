import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';

class ResellerAmountRow extends StatelessWidget {
  const ResellerAmountRow({required this.label, required this.amountMinor, super.key, this.color});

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
