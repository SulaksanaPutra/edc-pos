import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/financial/idr_formatter.dart';

class CouponRedeemBar extends StatefulWidget {
  const CouponRedeemBar({
    required this.appliedCoupon,
    required this.subtotalMinor,
    required this.isApplying,
    required this.errorMessage,
    required this.onApply,
    required this.onRemove,
    super.key,
  });

  final AppliedCoupon? appliedCoupon;
  final int subtotalMinor;
  final bool isApplying;
  final String? errorMessage;
  final ValueChanged<String> onApply;
  final VoidCallback onRemove;

  @override
  State<CouponRedeemBar> createState() => _CouponRedeemBarState();
}

class _CouponRedeemBarState extends State<CouponRedeemBar> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleApply() {
    final code = _controller.text.trim().toUpperCase();
    widget.onApply(code);
  }

  @override
  void didUpdateWidget(covariant CouponRedeemBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.appliedCoupon == null && widget.appliedCoupon != null) {
      _controller.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final coupon = widget.appliedCoupon;
    if (coupon != null) {
      final belowMinimum = widget.subtotalMinor < coupon.minSubtotalMinor;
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
                onPressed: widget.onRemove,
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

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Expanded(
          child: PosTextField(
            key: const ValueKey<String>('cart-coupon-input'),
            controller: _controller,
            labelText: 'Coupon code',
            hintText: 'Enter code',
            isMonospace: true,
            enabled: !widget.isApplying,
            textInputAction: TextInputAction.done,
            errorText: widget.errorMessage,
            onSubmitted: (_) => _handleApply(),
          ),
        ),
        const SizedBox(width: Spacing.sm),
        SizedBox(
          width: 92,
          height: 48,
          child: SecondaryButton(
            key: const ValueKey<String>('cart-coupon-apply-btn'),
            label: widget.isApplying ? '...' : 'Apply',
            isExpanded: true,
            isEnabled: !widget.isApplying,
            onPressed: widget.isApplying ? null : _handleApply,
          ),
        ),
      ],
    );
  }
}
