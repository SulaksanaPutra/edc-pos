import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/financial/idr_formatter.dart';

class CouponRedeemBar extends StatelessWidget {
  const CouponRedeemBar({
    required this.appliedCoupon,
    required this.subtotalMinor,
    required this.onOpenModal,
    required this.onRemove,
    super.key,
  });

  final AppliedCoupon? appliedCoupon;
  final int subtotalMinor;
  final VoidCallback onOpenModal;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final coupon = appliedCoupon;
    if (coupon != null) {
      final belowMinimum = subtotalMinor < coupon.minSubtotalMinor;
      return InsetContainer(
        key: const ValueKey<String>('cart-coupon-applied-card'),
        tone: belowMinimum ? InsetContainerTone.warning : InsetContainerTone.success,
        hasBorder: true,
        padding: const EdgeInsets.symmetric(horizontal: Spacing.sm, vertical: Spacing.xs),
        child: Row(
          children: <Widget>[
            Icon(
              LucideIcons.ticketPercent,
              size: PosIconSize.md,
              color: belowMinimum ? PosColors.onWarningContainer : PosColors.onSuccessContainer,
            ),
            const SizedBox(width: Spacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    coupon.code,
                    style: PosTypography.monoSm.copyWith(
                      color: belowMinimum
                          ? PosColors.onWarningContainer
                          : PosColors.onSuccessContainer,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    belowMinimum
                        ? 'Min order ${IdrFormatter.format(coupon.minSubtotalMinor)}'
                        : coupon.label,
                    style: PosTypography.labelMd.copyWith(
                      color: belowMinimum
                          ? PosColors.onWarningContainer
                          : PosColors.onSuccessContainer,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            Semantics(
              button: true,
              label: 'Remove coupon ${coupon.code}',
              child: IconButton(
                key: const ValueKey<String>('cart-coupon-remove-btn'),
                onPressed: onRemove,
                icon: const Icon(LucideIcons.x, size: PosIconSize.sm),
                color: belowMinimum ? PosColors.onWarningContainer : PosColors.onSuccessContainer,
                tooltip: 'Remove coupon',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              ),
            ),
          ],
        ),
      );
    }

    return SecondaryButton(
      key: const ValueKey<String>('cart-coupon-open-modal-btn'),
      label: 'Apply Coupon',
      leadingIcon: LucideIcons.ticketPercent,
      isExpanded: true,
      onPressed: onOpenModal,
    );
  }
}
