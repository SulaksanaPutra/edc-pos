import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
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
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/cart_line_row.dart';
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

        return DecoratedBox(
          decoration: const BoxDecoration(
            color: PosColors.surfaceContainer,
            border: Border(left: BorderSide(color: PosColors.outlineVariant)),
          ),
          child: PosFocusScopedKeyboardPadding(
            enabled: !isCompact,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _CartPanelHeader(
                  policy: resolvedPolicy,
                  orderNumber: orderNumber,
                  heldOrdersCount: state.heldOrdersCount,
                  hasItems: hasItems,
                  headerActionWidgets: cartHeaderActionWidgets,
                  onOpenHeldOrders: resolvedPolicy.canHoldOrders ? onOpenHeldOrders : null,
                  onClearCart: () {
                    bloc.add(const CartCleared());
                    onCartCleared?.call();
                  },
                ),
                Expanded(
                  child: hasItems
                      ? ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Spacing.md,
                            vertical: Spacing.xs,
                          ),
                          itemCount: state.items.length,
                          separatorBuilder: (context, index) =>
                              const Divider(height: 1, color: PosColors.outlineVariant),
                          itemBuilder: (context, index) {
                            final line = state.items[index];
                            return CartLineRow(
                              key: ValueKey<String>('cart-line-${line.id}'),
                              lineItem: line,
                              onIncrement: () => bloc.add(CartItemIncremented(line.id)),
                              onDecrement: () => bloc.add(CartItemDecremented(line.id)),
                              onRemove: () => bloc.add(CartItemRemoved(line.id)),
                            );
                          },
                        )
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

class _CartPanelHeader extends StatelessWidget {
  const _CartPanelHeader({
    required this.policy,
    required this.orderNumber,
    required this.heldOrdersCount,
    required this.hasItems,
    required this.onClearCart,
    this.headerActionWidgets,
    this.onOpenHeldOrders,
  });

  final RegisterModePolicy policy;
  final String orderNumber;
  final int heldOrdersCount;
  final bool hasItems;
  final List<Widget>? headerActionWidgets;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback onClearCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
      decoration: const BoxDecoration(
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
                  const SizedBox(height: Spacing.xs),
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
          const SizedBox(width: Spacing.xs),
          PosTextButton(
            key: const ValueKey<String>('cart-clear-btn'),
            onPressed: hasItems ? onClearCart : null,
            foregroundColor: PosColors.onErrorContainer,
            label: policy.clearCartLabel,
          ),
        ],
      ),
    );
  }
}
