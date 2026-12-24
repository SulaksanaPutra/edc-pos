import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/aegis_cart_line_row.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/aegis_cart_summary_footer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Reusable POS register live cart composite per `docs/ui-contract.md` Section 2.2.
///
/// Designed for identical reuse across the 1180x820 right pane and the 390x844
/// 90%-height cart modal bottom sheet.
class AegisCartPanel extends StatelessWidget {
  const AegisCartPanel({
    required this.onHoldOrder,
    required this.onSplitPayment,
    required this.onCharge,
    super.key,
    this.orderNumber = '#ORD-0001',
    this.onOpenHeldOrders,
    this.onTaxInfoPressed,
  });

  final String orderNumber;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback? onTaxInfoPressed;
  final VoidCallback onHoldOrder;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < AegisSpacing.tabletBreakpoint;

    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final bloc = context.read<CartBloc>();
        final hasItems = !state.isEmpty;

        return DecoratedBox(
          decoration: const BoxDecoration(
            color: AegisColors.surfaceContainer,
            border: Border(left: BorderSide(color: AegisColors.outlineVariant)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _CartPanelHeader(
                orderNumber: orderNumber,
                heldOrdersCount: state.heldOrdersCount,
                hasItems: hasItems,
                onOpenHeldOrders: onOpenHeldOrders,
                onClearCart: () => bloc.add(const CartCleared()),
              ),
              Expanded(
                child: hasItems
                    ? ListView.separated(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AegisSpacing.md,
                          vertical: AegisSpacing.xs,
                        ),
                        itemCount: state.items.length,
                        separatorBuilder: (context, index) =>
                            const Divider(height: 1, color: AegisColors.outlineVariant),
                        itemBuilder: (context, index) {
                          final line = state.items[index];
                          return AegisCartLineRow(
                            key: ValueKey<String>('cart-line-${line.id}'),
                            lineItem: line,
                            onIncrement: () => bloc.add(CartItemIncremented(line.id)),
                            onDecrement: () => bloc.add(CartItemDecremented(line.id)),
                          );
                        },
                      )
                    : const _EmptyCartPlaceholder(),
              ),
              AegisCartSummaryFooter(
                state: state,
                isCompact: isCompact,
                onDiscountChanged: (mode) => bloc.add(CartDiscountModeChanged(mode)),
                onTaxInfoPressed: onTaxInfoPressed,
                onHoldOrder: onHoldOrder,
                onSplitPayment: onSplitPayment,
                onCharge: onCharge,
              ),
            ],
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
    this.onOpenHeldOrders,
  });

  final String orderNumber;
  final int heldOrdersCount;
  final bool hasItems;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback onClearCart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.md, vertical: AegisSpacing.sm),
      decoration: const BoxDecoration(
        color: AegisColors.surfaceContainer,
        border: Border(bottom: BorderSide(color: AegisColors.outlineVariant)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text('Current Order', style: AegisTypography.titleMd),
                const SizedBox(height: AegisSpacing.xs),
                Text(
                  orderNumber,
                  style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (onOpenHeldOrders != null)
            Semantics(
              button: true,
              label: 'Open held orders, $heldOrdersCount held',
              child: InkWell(
                key: const ValueKey<String>('cart-held-badge-trigger'),
                onTap: onOpenHeldOrders,
                borderRadius: AegisRadii.pillRadius,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: Center(
                    child: AegisCountBadge(
                      label: 'Held ($heldOrdersCount)',
                      tone: heldOrdersCount > 0
                          ? AegisCountBadgeTone.warning
                          : AegisCountBadgeTone.neutral,
                    ),
                  ),
                ),
              ),
            )
          else
            AegisCountBadge(
              label: 'Held ($heldOrdersCount)',
              tone: heldOrdersCount > 0 ? AegisCountBadgeTone.warning : AegisCountBadgeTone.neutral,
            ),
          const SizedBox(width: AegisSpacing.xs),
          TextButton(
            key: const ValueKey<String>('cart-clear-btn'),
            onPressed: hasItems ? onClearCart : null,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: AegisColors.onErrorContainer,
              disabledForegroundColor: AegisColors.onSurfaceVariant,
            ),
            child: const Text('Clear Cart'),
          ),
        ],
      ),
    );
  }
}

class _EmptyCartPlaceholder extends StatelessWidget {
  const _EmptyCartPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AegisSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const AegisIconBadge(
              icon: Icons.shopping_cart_outlined,
              tone: AegisIconBadgeTone.neutralSubtle,
              size: AegisIconBadgeSize.xl,
              shape: AegisIconBadgeShape.circle,
            ),
            const SizedBox(height: AegisSpacing.md),
            const Text(
              'No items in cart',
              style: AegisTypography.titleMd,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AegisSpacing.xs),
            Text(
              'Select a product or enter a custom amount to start an order.',
              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
