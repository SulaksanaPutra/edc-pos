import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/value_objects/money.dart';

class CashDrawerCountCard extends StatelessWidget {
  const CashDrawerCountCard({
    required this.expectedCash,
    required this.countedCash,
    required this.onCountCash,
    required this.action,
    super.key,
  });

  final Money expectedCash;
  final Money? countedCash;
  final VoidCallback? onCountCash;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final copy = context.strings.supervisor;
    final counted = countedCash;
    final difference = counted == null ? null : counted - expectedCash;
    final isBalanced = difference != null && difference.isZero;
    final differenceColor = isBalanced
        ? PosColors.onSuccessContainer
        : PosColors.onWarningContainer;

    return PosSurfaceCard(
      padding: EdgeInsets.all(Spacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(copy.cashDrawer, style: PosTypography.titleMd.copyWith(color: PosColors.onSurface)),
          SizedBox(height: Spacing.lg),
          _CashDrawerRow(label: copy.expectedCash, amount: expectedCash),
          Divider(color: PosColors.outlineVariant, height: Spacing.section),
          if (counted != null) ...<Widget>[
            _CashDrawerRow(label: copy.countedCash, amount: counted),
            SizedBox(height: Spacing.md),
          ],
          PosSecondaryButton(
            key: const ValueKey<String>('eod-count-cash-btn'),
            label: copy.enterCountedCash,
            onPressed: onCountCash,
          ),
          if (difference != null) ...<Widget>[
            SizedBox(height: Spacing.md),
            PosInsetContainer(
              key: const ValueKey<String>('eod-cash-difference'),
              tone: isBalanced ? InsetContainerTone.success : InsetContainerTone.warning,
              padding: EdgeInsets.symmetric(horizontal: Spacing.lg, vertical: Spacing.md),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    copy.difference,
                    style: PosTypography.labelLg.copyWith(color: differenceColor),
                  ),
                  PosCurrencyText(
                    amountMinor: difference.minor,
                    style: PosTypography.labelLg.copyWith(color: differenceColor),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: Spacing.lg),
          action,
        ],
      ),
    );
  }
}

class _CashDrawerRow extends StatelessWidget {
  const _CashDrawerRow({required this.label, required this.amount});

  final String label;
  final Money amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        Text(label, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant)),
        PosCurrencyText(
          amountMinor: amount.minor,
          style: PosTypography.labelLg.copyWith(color: PosColors.onSurface),
        ),
      ],
    );
  }
}
