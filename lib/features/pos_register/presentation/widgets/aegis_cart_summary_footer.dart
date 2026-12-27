import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_docked_footer.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_filter_chip.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/domain/enums/access_mode.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:flutter/material.dart';

/// Pricing summary, discount toggle, PPN 11% info trigger, and primary CTA footer
/// for `AegisCartPanel` (Issue #41).
class AegisCartSummaryFooter extends StatelessWidget {
  const AegisCartSummaryFooter({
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
    final totalStyle = isCompact ? AegisTypography.displayLgMobile : AegisTypography.displayLg;

    return AegisDockedFooter(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          if (!isSelfCheckout) ...<Widget>[
            Wrap(
              spacing: AegisSpacing.sm,
              runSpacing: AegisSpacing.xs,
              children: <Widget>[
                AegisFilterChip(
                  key: const ValueKey<String>('cart-discount-none'),
                  label: 'None',
                  selected: state.discountMode == DiscountMode.none,
                  size: AegisFilterChipSize.compact,
                  onSelected: (_) => onDiscountChanged(DiscountMode.none),
                ),
                AegisFilterChip(
                  key: const ValueKey<String>('cart-discount-member'),
                  label: 'Member 10%',
                  selected: state.discountMode == DiscountMode.member10,
                  size: AegisFilterChipSize.compact,
                  onSelected: (_) => onDiscountChanged(DiscountMode.member10),
                ),
              ],
            ),
            const SizedBox(height: AegisSpacing.sm),
          ],
          _SummaryRow(label: 'Subtotal', amountMinor: state.subtotalMinor),
          if (state.discountMinor > 0) ...<Widget>[
            const SizedBox(height: AegisSpacing.xs),
            _SummaryRow(
              label: 'Discount (10%)',
              amountMinor: -state.discountMinor,
              valueColor: AegisColors.onSuccessContainer,
            ),
          ],
          const SizedBox(height: AegisSpacing.xs),
          Row(
            children: <Widget>[
              Text(
                'PPN 11%',
                style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
              ),
              if (onTaxInfoPressed != null)
                Semantics(
                  button: true,
                  label: 'PPN 11% tax breakdown info',
                  child: IconButton(
                    key: const ValueKey<String>('cart-tax-info-trigger'),
                    onPressed: onTaxInfoPressed,
                    icon: const Icon(Icons.info_outline, size: 18),
                    color: AegisColors.onSurfaceVariant,
                    tooltip: 'PPN 11% tax breakdown',
                    constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  ),
                ),
              const Spacer(),
              AegisCurrencyText(amountMinor: state.taxMinor, style: AegisTypography.bodyMd),
            ],
          ),
          const SizedBox(height: AegisSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: <Widget>[
              const Text('Total', style: AegisTypography.titleMd),
              const SizedBox(width: AegisSpacing.sm),
              Expanded(
                child: AegisCurrencyText(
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
          const SizedBox(height: AegisSpacing.md),
          if (!isSelfCheckout) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: AegisSecondaryButton(
                    key: const ValueKey<String>('cart-hold-order-btn'),
                    label: 'Hold Order',
                    isEnabled: hasItems,
                    isExpanded: true,
                    onPressed: hasItems ? onHoldOrder : null,
                  ),
                ),
                const SizedBox(width: AegisSpacing.sm),
                Expanded(
                  child: AegisSecondaryButton(
                    key: const ValueKey<String>('cart-split-payment-btn'),
                    label: 'Split Payment',
                    isEnabled: hasItems,
                    isExpanded: true,
                    onPressed: hasItems ? onSplitPayment : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AegisSpacing.sm),
          ],
          AegisPrimaryButton(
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
        Text(label, style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant)),
        const Spacer(),
        AegisCurrencyText(
          amountMinor: amountMinor,
          style: AegisTypography.bodyMd.copyWith(color: valueColor ?? AegisColors.onSurface),
        ),
      ],
    );
  }
}
