import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/capabilities/contracts/cart_items_capability.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_focus_scoped_keyboard_padding.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_text_button.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/application/register_mode_policy.dart';
import 'package:pos/features/register/capabilities/cart_items_capability.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/cart_summary_footer.dart';
import 'package:pos/features/register/presentation/widgets/coupon_redeem_modal.dart';

class CartPanel extends StatelessWidget {
  const CartPanel({
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.accessMode = AccessMode.cashierAdmin,
    this.policy,
    this.orderNumber = '',
    this.onHoldOrder,
    this.onCartCleared,
    this.onOpenHeldOrders,
    this.onOpenCouponModal,
    this.onTaxInfoPressed,
    this.cartHeaderActionWidgets,
    this.cartAddonWidgets,
    this.cartFooterActionWidgets,
    this.allowSplitPayment,
    this.cartItems,
  });

  final AccessMode accessMode;
  final RegisterModePolicy? policy;
  final String orderNumber;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback? onOpenCouponModal;
  final VoidCallback? onTaxInfoPressed;
  final List<Widget>? cartHeaderActionWidgets;
  final List<Widget>? cartAddonWidgets;
  final List<Widget>? cartFooterActionWidgets;
  final bool? allowSplitPayment;
  final CartItemsCapability? cartItems;
  final VoidCallback? onHoldOrder;
  final VoidCallback? onCartCleared;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;

  @override
  Widget build(BuildContext context) {
    final isCompact = !PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);
    final resolvedPolicy = policy ?? RegisterModePolicy.fromAccessMode(accessMode);

    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final bloc = context.read<CartBloc>();
        final hasItems = !state.isEmpty;

        return _CartPanelFrame(
          isFramed: !isCompact && Radii.panel > 0,
          child: PosFocusScopedKeyboardPadding(
            enabled: !isCompact,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _CartPanelHeader(
                  policy: resolvedPolicy,
                  orderNumber: orderNumber,
                  heldOrdersCount: state.heldOrdersCount,
                  canClear: hasItems || state.activeBooking != null,
                  headerActionWidgets: cartHeaderActionWidgets,
                  onOpenHeldOrders: resolvedPolicy.canHoldOrders ? onOpenHeldOrders : null,
                  onClearCart: () {
                    bloc.add(const CartCleared());
                    onCartCleared?.call();
                  },
                ),
                Expanded(
                  child: hasItems
                      ? (cartItems ?? const CartItemsListCapability()).buildItems(context)
                      : PosEmptyState(
                          icon: LucideIcons.shoppingCart,
                          title: resolvedPolicy.emptyCartTitle,
                          message: resolvedPolicy.emptyCartMessage,
                          idleNudge: true,
                        ),
                ),
                CartSummaryFooter(
                  state: state,
                  isCompact: isCompact,
                  policy: resolvedPolicy,
                  cartAddonWidgets: cartAddonWidgets,
                  cartFooterActionWidgets: cartFooterActionWidgets,
                  allowSplitPayment: allowSplitPayment,
                  onOpenCouponModal:
                      onOpenCouponModal ??
                      () => unawaited(
                        CouponRedeemModal.show(context: context, cartBloc: bloc, terminalId: ''),
                      ),
                  onRemoveCoupon: () => bloc.add(const CartCouponRemoved()),
                  onTaxInfoPressed: resolvedPolicy.canViewTaxBreakdown ? onTaxInfoPressed : null,
                  onHoldOrder: onHoldOrder,
                  onSplitPayment: onSplitPayment,
                  onCharge: onCharge,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CartPanelFrame extends StatelessWidget {
  const _CartPanelFrame({required this.isFramed, required this.child});

  final bool isFramed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final side = BorderSide(color: PosColors.outlineVariant);
    if (!isFramed) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: PosColors.surfaceContainer,
          border: Border(left: side),
        ),
        child: child,
      );
    }
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.fromBorderSide(side),
        borderRadius: Radii.panelRadius,
      ),
      child: ClipRRect(
        borderRadius: Radii.panelRadius,
        child: ColoredBox(color: PosColors.surfaceContainer, child: child),
      ),
    );
  }
}

class _CartPanelHeader extends StatelessWidget {
  const _CartPanelHeader({
    required this.policy,
    required this.orderNumber,
    required this.heldOrdersCount,
    required this.canClear,
    required this.onClearCart,
    this.headerActionWidgets,
    this.onOpenHeldOrders,
  });

  final RegisterModePolicy policy;
  final String orderNumber;
  final int heldOrdersCount;
  final bool canClear;
  final List<Widget>? headerActionWidgets;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback onClearCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: BoxDecoration(
        color: PosColors.surfaceContainer,
        border: Border(bottom: BorderSide(color: PosColors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(policy.cartTitle, style: PosTypography.titleMd),
                if (policy.showOrderNumber && orderNumber.isNotEmpty) ...<Widget>[
                  SizedBox(height: Spacing.xs),
                  Text(
                    orderNumber,
                    style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          if (headerActionWidgets case final actions?)
            for (final action in actions) action
          else if (policy.canHoldOrders && onOpenHeldOrders != null)
            PosPressable(
              key: const ValueKey<String>('cart-held-badge-trigger'),
              semanticLabel: context.strings.register.openHeldOrders(heldOrdersCount),
              onTap: onOpenHeldOrders,
              borderRadius: Radii.pillRadius,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: Center(
                  child: PosCountBadge(
                    label: context.strings.register.heldCount(heldOrdersCount),
                    tone: heldOrdersCount > 0 ? CountBadgeTone.warning : CountBadgeTone.neutral,
                  ),
                ),
              ),
            )
          else if (policy.canHoldOrders)
            PosCountBadge(
              label: context.strings.register.heldCount(heldOrdersCount),
              tone: heldOrdersCount > 0 ? CountBadgeTone.warning : CountBadgeTone.neutral,
            ),
          SizedBox(width: Spacing.xs),
          PosTextButton(
            key: const ValueKey<String>('cart-clear-btn'),
            onPressed: canClear ? onClearCart : null,
            foregroundColor: PosColors.onErrorContainer,
            label: policy.clearCartLabel,
          ),
        ],
      ),
    );
  }
}
