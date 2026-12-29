import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/focus_scoped_keyboard_padding.dart';
import 'package:pos/core/ui/primitives/count_badge.dart';
import 'package:pos/core/ui/primitives/empty_state.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:pos/features/pos_register/presentation/widgets/cart_line_row.dart';
import 'package:pos/features/pos_register/presentation/widgets/cart_summary_footer.dart';
import 'package:pos/features/pos_register/presentation/widgets/coupon_redeem_modal.dart';

class CartPanel extends StatelessWidget {
  const CartPanel({
    required this.onHoldOrder,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.accessMode = AccessMode.cashierAdmin,
    this.orderNumber = '',
    this.onOpenHeldOrders,
    this.onOpenCouponModal,
    this.onTaxInfoPressed,
  });

  final AccessMode accessMode;
  final String orderNumber;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback? onOpenCouponModal;
  final VoidCallback? onTaxInfoPressed;
  final VoidCallback onHoldOrder;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < Spacing.tabletBreakpoint;
    final isSelfCheckout = accessMode.isSelfCheckout;

    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final bloc = context.read<CartBloc>();
        final hasItems = !state.isEmpty;

        return DecoratedBox(
          decoration: const BoxDecoration(
            color: PosColors.surfaceContainer,
            border: Border(left: BorderSide(color: PosColors.outlineVariant)),
          ),
          child: FocusScopedKeyboardPadding(
            enabled: !isCompact,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                _CartPanelHeader(
                  orderNumber: orderNumber,
                  heldOrdersCount: state.heldOrdersCount,
                  hasItems: hasItems,
                  isSelfCheckout: isSelfCheckout,
                  onOpenHeldOrders: isSelfCheckout ? null : onOpenHeldOrders,
                  onClearCart: () => bloc.add(const CartCleared()),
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
                              onRemove: isSelfCheckout
                                  ? () => bloc.add(CartItemRemoved(line.id))
                                  : null,
                            );
                          },
                        )
                      : EmptyState(
                          icon: LucideIcons.shoppingCart,
                          title: isSelfCheckout
                              ? 'Scan your first item to begin'
                              : 'No items in cart',
                          message: isSelfCheckout
                              ? 'Scan a barcode or tap an item on the left to add it to your basket.'
                              : 'Select a product or enter a custom amount to start an order.',
                          idleNudge: true,
                        ),
                ),
                CartSummaryFooter(
                  state: state,
                  isCompact: isCompact,
                  accessMode: accessMode,
                  onOpenCouponModal:
                      onOpenCouponModal ??
                      () => unawaited(CouponRedeemModal.show(context: context, cartBloc: bloc)),
                  onRemoveCoupon: () => bloc.add(const CartCouponRemoved()),
                  onTaxInfoPressed: isSelfCheckout ? null : onTaxInfoPressed,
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
    required this.orderNumber,
    required this.heldOrdersCount,
    required this.hasItems,
    required this.onClearCart,
    this.isSelfCheckout = false,
    this.onOpenHeldOrders,
  });

  final String orderNumber;
  final int heldOrdersCount;
  final bool hasItems;
  final bool isSelfCheckout;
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
                Text(
                  isSelfCheckout ? 'Your Basket' : 'Current Order',
                  style: PosTypography.titleMd,
                ),
                if (!isSelfCheckout && orderNumber.isNotEmpty) ...<Widget>[
                  const SizedBox(height: Spacing.xs),
                  Text(
                    orderNumber,
                    style: PosTypography.monoSm.copyWith(color: PosColors.onSurfaceVariant),
                  ),
                ],
              ],
            ),
          ),
          if (!isSelfCheckout && onOpenHeldOrders != null)
            Semantics(
              button: true,
              label: 'Open held orders, $heldOrdersCount held',
              child: InkWell(
                key: const ValueKey<String>('cart-held-badge-trigger'),
                onTap: onOpenHeldOrders,
                borderRadius: Radii.pillRadius,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: Center(
                    child: CountBadge(
                      label: 'Held ($heldOrdersCount)',
                      tone: heldOrdersCount > 0 ? CountBadgeTone.warning : CountBadgeTone.neutral,
                    ),
                  ),
                ),
              ),
            )
          else if (!isSelfCheckout)
            CountBadge(
              label: 'Held ($heldOrdersCount)',
              tone: heldOrdersCount > 0 ? CountBadgeTone.warning : CountBadgeTone.neutral,
            ),
          const SizedBox(width: Spacing.xs),
          TextButton(
            key: const ValueKey<String>('cart-clear-btn'),
            onPressed: hasItems ? onClearCart : null,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: PosColors.onErrorContainer,
              disabledForegroundColor: PosColors.onSurfaceVariant,
            ),
            child: Text(isSelfCheckout ? 'Start Over' : 'Clear Cart'),
          ),
        ],
      ),
    );
  }
}
