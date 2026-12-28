import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_count_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_empty_state.dart';
import 'package:aegistill_mpos/domain/enums/access_mode.dart';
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
    this.accessMode = AccessMode.cashierAdmin,
    this.orderNumber = '',
    this.onOpenHeldOrders,
    this.onTaxInfoPressed,
  });

  final AccessMode accessMode;
  final String orderNumber;
  final VoidCallback? onOpenHeldOrders;
  final VoidCallback? onTaxInfoPressed;
  final VoidCallback onHoldOrder;
  final VoidCallback onSplitPayment;
  final VoidCallback onCharge;

  @override
  Widget build(BuildContext context) {
    final isCompact = MediaQuery.sizeOf(context).width < AegisSpacing.tabletBreakpoint;
    final isSelfCheckout = accessMode.isSelfCheckout;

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
                isSelfCheckout: isSelfCheckout,
                onOpenHeldOrders: isSelfCheckout ? null : onOpenHeldOrders,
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
                            onRemove: isSelfCheckout
                                ? () => bloc.add(CartItemRemoved(line.id))
                                : null,
                          );
                        },
                      )
                    : AegisEmptyState(
                        icon: Icons.shopping_cart_outlined,
                        title: isSelfCheckout
                            ? 'Scan your first item to begin'
                            : 'No items in cart',
                        message: isSelfCheckout
                            ? 'Scan a barcode or tap an item on the left to add it to your basket.'
                            : 'Select a product or enter a custom amount to start an order.',
                      ),
              ),
              AegisCartSummaryFooter(
                state: state,
                isCompact: isCompact,
                accessMode: accessMode,
                onDiscountChanged: (mode) => bloc.add(CartDiscountModeChanged(mode)),
                onTaxInfoPressed: isSelfCheckout ? null : onTaxInfoPressed,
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
                Text(
                  isSelfCheckout ? 'Your Basket' : 'Current Order',
                  style: AegisTypography.titleMd,
                ),
                if (!isSelfCheckout && orderNumber.isNotEmpty) ...<Widget>[
                  const SizedBox(height: AegisSpacing.xs),
                  Text(
                    orderNumber,
                    style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurfaceVariant),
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
          else if (!isSelfCheckout)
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
            child: Text(isSelfCheckout ? 'Start Over' : 'Clear Cart'),
          ),
        ],
      ),
    );
  }
}
