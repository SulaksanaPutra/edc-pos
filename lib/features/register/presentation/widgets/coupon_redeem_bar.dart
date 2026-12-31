import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/pos_copy.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/pos_palette.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/domain/entities/applied_coupon.dart';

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
      final belowMinimum = subtotalMinor < coupon.minSubtotalMinor.minor;
      final toneColor = belowMinimum ? PosColors.onWarningContainer : PosColors.onSuccessContainer;

      return Row(
        key: const ValueKey<String>('cart-coupon-applied-card'),
        children: <Widget>[
          Expanded(
            child: Row(
              children: <Widget>[
                Flexible(
                  child: Text(
                    context.strings.register.couponWithCode(
                      context.posCopy.couponLabel,
                      coupon.code,
                    ),
                    style: PosTypography.bodyMd.copyWith(color: toneColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                PosPressable(
                  key: const ValueKey<String>('cart-coupon-remove-btn'),
                  semanticLabel: context.strings.register.removeCoupon(coupon.code),
                  onTap: onRemove,
                  borderRadius: Radii.pillRadius,
                  child: Padding(
                    padding: const EdgeInsets.all(Spacing.xs),
                    child: Icon(LucideIcons.x, size: PosIconSize.sm, color: toneColor),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Spacing.sm),
          if (belowMinimum)
            Text(
              context.strings.register.minSpend(coupon.minSubtotalMinor.format()),
              style: PosTypography.labelMd.copyWith(color: toneColor),
            )
          else
            PosCurrencyText(
              amountMinor: -discountMinor,
              style: PosTypography.bodyMd.copyWith(color: toneColor),
            ),
        ],
      );
    }

    return PosPressable(
      key: const ValueKey<String>('cart-coupon-open-modal-btn'),
      semanticLabel: context.strings.register.applyCouponAction,
      onTap: onOpenModal,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: <Widget>[
            Text(
              context.posCopy.couponLabel,
              style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
            ),
            const Spacer(),
            Text(
              context.strings.common.add,
              style: PosTypography.labelMd.copyWith(color: context.posColors.primary),
            ),
            const SizedBox(width: Spacing.xxs),
            Icon(LucideIcons.plus, size: PosIconSize.sm, color: context.posColors.primary),
          ],
        ),
      ),
    );
  }
}
