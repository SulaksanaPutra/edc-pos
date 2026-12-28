import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/docked_footer.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/filter_chip.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';

class CartSummaryFooter extends StatelessWidget {
  const CartSummaryFooter({
    required this.state,
    required this.isCompact,
    required this.onDiscountChanged,
    required this.onHoldOrder,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.accessMode = AccessMode.cashierAdmin,
    this.onTaxInfoPressed,
  });

  final CartState state;
  final bool isCompact;
  final AccessMode accessMode;
  final ValueChanged<DiscountMode> onDiscountChanged;
  final VoidCallback? onTaxInfoPressed;
  final VoidCallback onHoldOrder;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;

  @override
  Widget build(BuildContext context) {
    final hasItems = !state.isEmpty;
    final isSelfCheckout = accessMode.isSelfCheckout;
    final totalStyle = isCompact ? PosTypography.displayLgMobile : PosTypography.displayLg;

    return DockedFooter(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!isSelfCheckout) ...<Widget>[
            Wrap(
              spacing: Spacing.sm,
              runSpacing: Spacing.xs,
              children: <Widget>[
                PosFilterChip(
                  key: const ValueKey<String>('cart-discount-none'),
                  label: 'None',
                  selected: state.discountMode == DiscountMode.none,
                  size: PosFilterChipSize.compact,
                  onSelected: (_) => onDiscountChanged(DiscountMode.none),
                ),
                PosFilterChip(
                  key: const ValueKey<String>('cart-discount-member'),
                  label: 'Member 10%',
                  selected: state.discountMode == DiscountMode.member10,
                  size: PosFilterChipSize.compact,
                  onSelected: (_) => onDiscountChanged(DiscountMode.member10),
                ),
              ],
            ),
            const SizedBox(height: Spacing.sm),
          ],
          _SummaryRow(label: 'Subtotal', amountMinor: state.subtotalMinor),
          if (state.discountMinor > 0) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            _SummaryRow(
              label: 'Discount (10%)',
              amountMinor: -state.discountMinor,
              valueColor: PosColors.onSuccessContainer,
            ),
          ],
          const SizedBox(height: Spacing.xs),
          Row(
            children: <Widget>[
              Text(
                'PPN 11%',
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              if (onTaxInfoPressed != null) ...<Widget>[
                const SizedBox(width: Spacing.xs),
                Semantics(
                  button: true,
                  label: 'PPN 11% tax breakdown info',
                  child: IconButton(
                    key: const ValueKey<String>('cart-tax-info-trigger'),
                    onPressed: onTaxInfoPressed,
                    icon: const Icon(LucideIcons.info, size: PosIconSize.sm),
                    color: PosColors.onSurfaceVariant,
                    tooltip: 'PPN 11% tax breakdown',
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    constraints: const BoxConstraints(),
                  ),
                ),
              ],
              const Spacer(),
              CurrencyText(amountMinor: state.taxMinor, style: PosTypography.bodyMd),
            ],
          ),
          const SizedBox(height: Spacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              const Text('Total', style: PosTypography.titleMd),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: CurrencyText(
                  key: const ValueKey<String>('cart-total-amount'),
                  amountMinor: state.totalMinor,
                  style: totalStyle,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          if (!isSelfCheckout) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: SecondaryButton(
                    key: const ValueKey<String>('cart-hold-order-btn'),
                    label: 'Hold Order',
                    isEnabled: hasItems,
                    isExpanded: true,
                    onPressed: hasItems ? onHoldOrder : null,
                  ),
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: SecondaryButton(
                    key: const ValueKey<String>('cart-split-payment-btn'),
                    label: 'Split Payment',
                    isEnabled: hasItems,
                    isExpanded: true,
                    onPressed: hasItems ? onSplitPayment : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: Spacing.sm),
          ],
          PrimaryButton(
            key: const ValueKey<String>('cart-charge-btn'),
            label: isSelfCheckout ? 'Pay Now' : 'Charge',
            isEnabled: hasItems,
            enableTapGuard: false,
            onPressed: hasItems ? onCharge : null,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.amountMinor, this.valueColor});

  final String label;
  final int amountMinor;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(label, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant)),
        const Spacer(),
        CurrencyText(
          amountMinor: amountMinor,
          style: PosTypography.bodyMd.copyWith(color: valueColor ?? PosColors.onSurface),
        ),
      ],
    );
  }
}
