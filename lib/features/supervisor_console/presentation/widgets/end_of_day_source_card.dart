import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/value_objects/money.dart';

class EndOfDaySourceCard extends StatelessWidget {
  const EndOfDaySourceCard({
    required this.title,
    required this.total,
    required this.rows,
    super.key,
  });

  final String title;
  final Money? total;
  final List<(String, Money?)> rows;

  @override
  Widget build(BuildContext context) {
    return PosSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(title, style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant)),
          SizedBox(height: Spacing.xs),
          _AmountOrMissing(
            amount: total,
            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
          ),
          SizedBox(height: Spacing.sm),
          for (final (label, amount) in rows)
            Padding(
              padding: EdgeInsets.only(top: Spacing.xs),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      label,
                      style: PosTypography.labelSm.copyWith(color: PosColors.onSurfaceVariant),
                    ),
                  ),
                  SizedBox(width: Spacing.xs),
                  _AmountOrMissing(
                    amount: amount,
                    style: PosTypography.labelSm.copyWith(color: PosColors.onSurface),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _AmountOrMissing extends StatelessWidget {
  const _AmountOrMissing({required this.amount, required this.style});

  final Money? amount;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final value = amount;
    return value == null
        ? Text(context.strings.supervisor.notAvailable, style: style)
        : PosCurrencyText(amountMinor: value.minor, style: style);
  }
}
