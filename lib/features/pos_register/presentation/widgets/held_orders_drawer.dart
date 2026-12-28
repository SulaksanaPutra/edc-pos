import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/slide_over_drawer.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/empty_state.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:pos/features/pos_register/presentation/widgets/cart_line_row.dart';

class HeldOrdersDrawer extends StatefulWidget {
  const HeldOrdersDrawer({super.key, this.onClose});

  final VoidCallback? onClose;

  static Future<void> show({required BuildContext context, required CartBloc cartBloc}) {
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    Widget buildRoute(BuildContext routeContext) => BlocProvider<CartBloc>.value(
      value: cartBloc,
      child: HeldOrdersDrawer(onClose: () => Navigator.of(routeContext).maybePop()),
    );
    if (isTablet) {
      return showGeneralDialog<void>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Close Held Orders',
        barrierColor: PosColors.scrim,
        transitionDuration: Motion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => buildRoute(dialogContext),
      );
    }
    return Navigator.of(
      context,
      rootNavigator: true,
    ).push<void>(MaterialPageRoute<void>(fullscreenDialog: true, builder: buildRoute));
  }

  @override
  State<HeldOrdersDrawer> createState() => _HeldOrdersDrawerState();
}

class _HeldOrdersDrawerState extends State<HeldOrdersDrawer> {
  final ValueNotifier<String?> _pendingDiscardOrderId = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _pendingDiscardOrderId.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final bloc = context.read<CartBloc>();
        final title = state.heldOrdersCount > 0
            ? 'Held Orders (${state.heldOrdersCount})'
            : 'Held Orders';

        return SlideOverDrawer(
          title: title,
          onClose: widget.onClose,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (state.heldOrders.isEmpty)
                const EmptyState(
                  icon: LucideIcons.circlePause,
                  title: 'No held orders',
                  message: 'Use Hold Order on the register to save a cart for later.',
                )
              else
                ValueListenableBuilder<String?>(
                  valueListenable: _pendingDiscardOrderId,
                  builder: (context, pendingDiscardId, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (var index = 0; index < state.heldOrders.length; index++) ...<Widget>[
                          if (index > 0) const SizedBox(height: Spacing.sm),
                          _HeldOrderCard(
                            order: state.heldOrders[index],
                            items:
                                state.heldOrderItems[state.heldOrders[index].id] ??
                                const <OrderLineItem>[],
                            isConfirmingDiscard: pendingDiscardId == state.heldOrders[index].id,
                            onResume: () =>
                                bloc.add(CartHeldOrderResumed(state.heldOrders[index].id)),
                            onRequestDiscard: () =>
                                _pendingDiscardOrderId.value = state.heldOrders[index].id,
                            onCancelDiscard: () => _pendingDiscardOrderId.value = null,
                            onConfirmDiscard: () {
                              final targetId = state.heldOrders[index].id;
                              _pendingDiscardOrderId.value = null;
                              bloc.add(CartHeldOrderDiscarded(targetId));
                            },
                          ),
                        ],
                      ],
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HeldOrderCard extends StatelessWidget {
  const _HeldOrderCard({
    required this.order,
    required this.items,
    required this.isConfirmingDiscard,
    required this.onResume,
    required this.onRequestDiscard,
    required this.onCancelDiscard,
    required this.onConfirmDiscard,
  });

  final Order order;
  final List<OrderLineItem> items;
  final bool isConfirmingDiscard;
  final VoidCallback onResume;
  final VoidCallback onRequestDiscard;
  final VoidCallback onCancelDiscard;
  final VoidCallback onConfirmDiscard;

  String _formatTime(int epochMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).toLocal();
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final note = order.note?.trim();
    final hasCustomNote = note != null && note.isNotEmpty && note != 'Held Order';
    final displayReceiptNumber = order.receiptNumber.startsWith('#')
        ? order.receiptNumber.substring(1)
        : order.receiptNumber;

    return InsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      displayReceiptNumber,
                      style: PosTypography.monoSm.copyWith(color: PosColors.onSurface),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: Spacing.xxs),
                    Text(
                      'Held ${_formatTime(order.createdAtServerMs)}',
                      style: PosTypography.labelMd.copyWith(
                        color: PosColors.onSurfaceVariant,
                        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              CurrencyText(amountMinor: order.totalMinor, style: PosTypography.titleMd),
            ],
          ),
          if (hasCustomNote) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            Text(note, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant)),
          ],
          if (items.isNotEmpty) ...<Widget>[
            const SizedBox(height: Spacing.sm),
            const Divider(height: 1, color: PosColors.outlineVariant),
            for (var index = 0; index < items.length; index++) ...<Widget>[
              if (index > 0) const Divider(height: 1, color: PosColors.outlineVariant),
              OrderLineSummaryRow(
                name: items[index].name,
                unitPriceMinor: items[index].unitPriceMinor,
                quantity: items[index].quantity,
                lineTotalMinor: items[index].lineTotalMinor,
                customNote: items[index].customNote,
              ),
            ],
            const Divider(height: 1, color: PosColors.outlineVariant),
          ],
          const SizedBox(height: Spacing.sm),
          if (isConfirmingDiscard)
            Row(
              children: <Widget>[
                Expanded(
                  child: SecondaryButton(
                    key: ValueKey<String>('held-order-cancel-discard-${order.id}'),
                    label: 'Keep',
                    onPressed: onCancelDiscard,
                  ),
                ),
                const SizedBox(width: Spacing.xs),
                Expanded(
                  child: PrimaryButton(
                    key: ValueKey<String>('held-order-confirm-discard-${order.id}'),
                    label: 'Confirm Discard',
                    enableTapGuard: false,
                    onPressed: onConfirmDiscard,
                  ),
                ),
              ],
            )
          else
            Row(
              children: <Widget>[
                SecondaryButton(
                  key: ValueKey<String>('held-order-discard-${order.id}'),
                  label: 'Discard',
                  onPressed: onRequestDiscard,
                ),
                const SizedBox(width: Spacing.sm),
                Expanded(
                  child: PrimaryButton(
                    key: ValueKey<String>('held-order-resume-${order.id}'),
                    label: 'Resume Order',
                    enableTapGuard: false,
                    onPressed: onResume,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
