import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_docked_footer.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/application/register_mode_policy.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/coupon_redeem_bar.dart';

class CartSummaryFooter extends StatelessWidget {
  const CartSummaryFooter({
    required this.state,
    required this.isCompact,
    required this.onRemoveCoupon,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.accessMode = AccessMode.cashierAdmin,
    this.policy,
    this.onOpenCouponModal,
    this.onHoldOrder,
    this.onTaxInfoPressed,
    this.cartAddonWidgets,
    this.cartFooterActionWidgets,
    this.allowSplitPayment,
  });

  final CartState state;
  final bool isCompact;
  final AccessMode accessMode;
  final RegisterModePolicy? policy;
  final VoidCallback? onOpenCouponModal;
  final VoidCallback onRemoveCoupon;
  final VoidCallback? onTaxInfoPressed;
  final List<Widget>? cartAddonWidgets;
  final List<Widget>? cartFooterActionWidgets;
  final bool? allowSplitPayment;
  final VoidCallback? onHoldOrder;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;

  @override
  Widget build(BuildContext context) {
    final hasItems = !state.isEmpty;
    final copy = context.posCopy;
    final resolvedPolicy = policy ?? RegisterModePolicy.fromAccessMode(accessMode);
    final showSplit = resolvedPolicy.canSplitPayment && (allowSplitPayment ?? true);
    final isNothingDue = hasItems && state.totalMinor == 0;
    final totalStyle = isCompact ? PosTypography.displayLgMobile : PosTypography.displayLg;

    final secondaryActions = <Widget>[
      if (cartFooterActionWidgets case final actions?)
        ...actions
      else if (resolvedPolicy.canHoldOrders && onHoldOrder != null)
        PosSecondaryButton(
          key: const ValueKey<String>('cart-hold-order-btn'),
          label: copy.holdOrderLabel,
          isEnabled: hasItems,
          isExpanded: true,
          onPressed: hasItems ? onHoldOrder : null,
        ),
      if (showSplit)
        PosSecondaryButton(
          key: const ValueKey<String>('cart-split-payment-btn'),
          label: copy.splitPaymentLabel,
          isEnabled: hasItems && !isNothingDue,
          isExpanded: true,
          onPressed: hasItems && !isNothingDue ? onSplitPayment : null,
        ),
    ];

    return PosDockedFooter(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _SummaryRow(label: copy.subtotalLabel, amountMinor: state.subtotalMinor),
          if (cartAddonWidgets case final addons?)
            for (final addon in addons) ...<Widget>[SizedBox(height: Spacing.xs), addon]
          else if (onOpenCouponModal case final openCouponModal?) ...<Widget>[
            SizedBox(height: Spacing.xs),
            CouponRedeemBar(
              appliedCoupon: state.appliedCoupon,
              subtotalMinor: state.subtotalMinor,
              discountMinor: state.discountMinor,
              onOpenModal: openCouponModal,
              onRemove: onRemoveCoupon,
            ),
          ],
          if (state.appliedCoupon == null && state.discountMinor > 0) ...<Widget>[
            SizedBox(height: Spacing.xs),
            _SummaryRow(
              label: context.strings.register.discount10,
              amountMinor: -state.discountMinor,
              valueColor: PosColors.onSuccessContainer,
            ),
          ],
          SizedBox(height: Spacing.xs),
          Row(
            children: <Widget>[
              Text(
                state.pricing.tax.displayLabel,
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              if (onTaxInfoPressed != null) ...<Widget>[
                SizedBox(width: Spacing.xs),
                Tooltip(
                  message: context.strings.register.taxTooltip(state.pricing.tax.displayLabel),
                  child: PosPressable(
                    key: const ValueKey<String>('cart-tax-info-trigger'),
                    semanticLabel: context.strings.register.taxInfo(state.pricing.tax.displayLabel),
                    onTap: onTaxInfoPressed,
                    borderRadius: Radii.pillRadius,
                    child: Padding(
                      padding: EdgeInsets.all(Spacing.xxs),
                      child: Icon(
                        LucideIcons.info,
                        size: PosIconSize.sm,
                        color: PosColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              PosCurrencyText(amountMinor: state.taxMinor, style: PosTypography.bodyMd),
            ],
          ),
          if (state.depositPaidMinor > 0 || (state.activeBooking?.hasCredit ?? false)) ...<Widget>[
            SizedBox(height: Spacing.xs),
            _DepositPaidRow(amountMinor: state.depositPaidMinor, booking: state.activeBooking),
          ],
          SizedBox(height: Spacing.sm),
          Row(
            children: <Widget>[
              Text(
                state.depositPaidMinor > 0 ? context.strings.register.balanceDue : copy.totalLabel,
                style: PosTypography.titleMd,
                softWrap: false,
              ),
              SizedBox(width: Spacing.md),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: PosCurrencyText(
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
          SizedBox(height: Spacing.md),
          if (secondaryActions.isNotEmpty) ...<Widget>[
            Row(
              children: <Widget>[
                for (var i = 0; i < secondaryActions.length; i++) ...<Widget>[
                  if (i > 0) SizedBox(width: Spacing.sm),
                  Expanded(child: secondaryActions[i]),
                ],
              ],
            ),
            SizedBox(height: Spacing.sm),
          ],
          PosPrimaryButton(
            key: const ValueKey<String>('cart-charge-btn'),
            label: isNothingDue && resolvedPolicy.canCloseWithNothingDue
                ? context.strings.register.closeBill
                : resolvedPolicy.primaryCheckoutLabel,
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
    final credit = activeBooking == null || !activeBooking.hasCredit
        ? null
        : activeBooking.availableForBillMinor;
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
                credit == null
                    ? context.strings.register.depositPaid
                    : context.strings.register.bookingCredit,
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              if (activeBooking != null) ...<Widget>[
                SizedBox(height: Spacing.xxs),
                Text(
                  '${activeBooking.guestName} · ${activeBooking.bookingCode}',
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              if (credit != null) ...<Widget>[
                SizedBox(height: Spacing.xxs),
                Text(
                  key: const ValueKey<String>('cart-credit-left'),
                  context.strings.register.creditLeft(
                    (credit - Money(amountMinor, credit.currency)).format(),
                  ),
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurfaceVariant),
                ),
              ],
            ],
          ),
        ),
        SizedBox(width: Spacing.sm),
        PosCurrencyText(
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
        PosCurrencyText(
          amountMinor: amountMinor,
          style: PosTypography.bodyMd.copyWith(color: valueColor ?? PosColors.onSurface),
        ),
      ],
    );
  }
}
