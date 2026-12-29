import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/financial/idr_formatter.dart';

class CouponRedeemBar extends StatelessWidget {
  const CouponRedeemBar({
    required this.appliedCoupon,
    required this.subtotalMinor,
    required this.discountMinor,
    required this.onOpenModal,
    required this.onRemove,
    super.key,
  });

  final AppliedCoupon? appliedCoupon;
  final int subtotalMinor;
  final int discountMinor;
  final VoidCallback onOpenModal;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final coupon = appliedCoupon;
    if (coupon != null) {
      final belowMinimum = subtotalMinor < coupon.minSubtotalMinor;
      final toneColor = belowMinimum ? PosColors.onWarningContainer : PosColors.onSuccessContainer;

      return Row(
        key: const ValueKey<String>('cart-coupon-applied-card'),
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    'Coupon (${coupon.code})',
                    style: PosTypography.bodyMd.copyWith(color: toneColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Semantics(
                  button: true,
                  label: 'Remove coupon ${coupon.code}',
                  child: InkWell(
                    key: const ValueKey<String>('cart-coupon-remove-btn'),
                    onTap: onRemove,
                    borderRadius: Radii.pillRadius,
                    child: Padding(
                      padding: const EdgeInsets.all(Spacing.xs),
                      child: Icon(LucideIcons.x, size: PosIconSize.sm, color: toneColor),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          if (belowMinimum)
            Text(
              'Min ${IdrFormatter.format(coupon.minSubtotalMinor)}',
              style: PosTypography.labelMd.copyWith(color: toneColor),
            )
          else
            CurrencyText(
              amountMinor: -discountMinor,
              style: PosTypography.bodyMd.copyWith(color: toneColor),
            ),
        ],
      );
    }

    return Semantics(
      button: true,
      label: 'Apply coupon',
      child: InkWell(
        key: const ValueKey<String>('cart-coupon-open-modal-btn'),
        onTap: onOpenModal,
        borderRadius: Radii.controlRadius,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: Spacing.xxs),
          child: Row(
            children: <Widget>[
              Text(
                'Coupon',
                style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
              ),
              const Spacer(),
              Text('Add', style: PosTypography.labelMd.copyWith(color: PosColors.primary)),
              const SizedBox(width: Spacing.xxs),
              const Icon(LucideIcons.plus, size: PosIconSize.sm, color: PosColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
