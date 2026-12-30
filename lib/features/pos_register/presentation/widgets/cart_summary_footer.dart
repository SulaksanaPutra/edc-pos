import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/docked_footer.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/pos_register/application/register_mode_policy.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:pos/features/pos_register/presentation/widgets/coupon_redeem_bar.dart';

class CartSummaryFooter extends StatelessWidget {
  const CartSummaryFooter({
    required this.state,
    required this.isCompact,
    required this.onOpenCouponModal,
    required this.onRemoveCoupon,
    required this.onHoldOrder,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.accessMode = AccessMode.cashierAdmin,
    this.policy,
    this.onTaxInfoPressed,
  });

  final CartState state;
  final bool isCompact;
  final AccessMode accessMode;
  final RegisterModePolicy? policy;
  final VoidCallback onOpenCouponModal;
  final VoidCallback onRemoveCoupon;
  final VoidCallback? onTaxInfoPressed;
  final VoidCallback onHoldOrder;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;

  @override
  Widget build(BuildContext context) {
    final hasItems = !state.isEmpty;
    final resolvedPolicy = policy ?? RegisterModePolicy.fromAccessMode(accessMode);
    final totalStyle = isCompact ? PosTypography.displayLgMobile : PosTypography.displayLg;

    return DockedFooter(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _SummaryRow(label: 'Subtotal', amountMinor: state.subtotalMinor),
          const SizedBox(height: Spacing.xs),
          CouponRedeemBar(
            appliedCoupon: state.appliedCoupon,
            subtotalMinor: state.subtotalMinor,
            discountMinor: state.discountMinor,
            onOpenModal: onOpenCouponModal,
            onRemove: onRemoveCoupon,
          ),
          if (state.appliedCoupon == null && state.discountMinor > 0) ...<Widget>[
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
                  child: Tooltip(
                    message: 'PPN 11% tax breakdown',
                    child: InkWell(
                      key: const ValueKey<String>('cart-tax-info-trigger'),
                      onTap: onTaxInfoPressed,
                      borderRadius: Radii.pillRadius,
                      child: const Padding(
                        padding: EdgeInsets.all(Spacing.xxs),
                        child: Icon(
                          LucideIcons.info,
                          size: PosIconSize.sm,
                          color: PosColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              CurrencyText(amountMinor: state.taxMinor, style: PosTypography.bodyMd),
            ],
          ),
          if (state.depositPaidMinor > 0) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            _DepositPaidRow(amountMinor: state.depositPaidMinor, booking: state.activeBooking),
          ],
          const SizedBox(height: Spacing.sm),
          Row(
            children: <Widget>[
              Text(
                state.depositPaidMinor > 0 ? 'Balance Due' : 'Total',
                style: PosTypography.titleMd,
                softWrap: false,
              ),
              const SizedBox(width: Spacing.md),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: CurrencyText(
                      key: const ValueKey<String>('cart-total-amount'),
                      amountMinor: state.totalMinor,
                      style: totalStyle,
                      animate: true,
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      softWrap: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.md),
          if (resolvedPolicy.canHoldOrders || resolvedPolicy.canSplitPayment) ...<Widget>[
            Row(
              children: <Widget>[
                if (resolvedPolicy.canHoldOrders)
                  Expanded(
                    child: SecondaryButton(
                      key: const ValueKey<String>('cart-hold-order-btn'),
                      label: 'Hold Order',
                      isEnabled: hasItems,
                      isExpanded: true,
                      onPressed: hasItems ? onHoldOrder : null,
                    ),
                  ),
                if (resolvedPolicy.canHoldOrders && resolvedPolicy.canSplitPayment)
                  const SizedBox(width: Spacing.sm),
                if (resolvedPolicy.canSplitPayment)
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
            label: resolvedPolicy.primaryCheckoutLabel,
            isEnabled: hasItems,
            enableTapGuard: false,
            onPressed: hasItems ? onCharge : null,
          ),
        ],
      ),
    );
  }
}

class _DepositPaidRow extends StatelessWidget {
  const _DepositPaidRow({required this.amountMinor, this.booking});

  final int amountMinor;
  final Booking? booking;

  @override
  Widget build(BuildContext context) {
    final activeBooking = booking;
    return Row(
      key: const ValueKey<String>('cart-deposit-paid-row'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Deposit Paid',
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              if (activeBooking != null) ...<Widget>[
                const SizedBox(height: Spacing.xxs),
                Text(
                  '${activeBooking.guestName} · ${activeBooking.bookingCode}',
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: Spacing.sm),
        CurrencyText(
          amountMinor: -amountMinor,
          style: PosTypography.bodyMd.copyWith(color: PosColors.onSuccessContainer),
        ),
      ],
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
