import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/slide_over_drawer.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/empty_state.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';

class HeldOrdersDrawer extends StatefulWidget {
  const HeldOrdersDrawer({
    required this.currentOrderNumber,
    required this.registerLabel,
    super.key,
    this.onClose,
  });

  final String currentOrderNumber;
  final String registerLabel;
  final VoidCallback? onClose;

  static Future<void> show({
    required BuildContext context,
    required CartBloc cartBloc,
    required String currentOrderNumber,
    required String registerLabel,
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;
    Widget buildRoute(BuildContext routeContext) => BlocProvider<CartBloc>.value(
      value: cartBloc,
      child: HeldOrdersDrawer(
        currentOrderNumber: currentOrderNumber,
        registerLabel: registerLabel,
        onClose: () => Navigator.of(routeContext).maybePop(),
      ),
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
  final TextEditingController _noteController = TextEditingController();
  final ValueNotifier<String?> _pendingDiscardOrderId = ValueNotifier<String?>(null);

  @override
  void dispose() {
    _noteController.dispose();
    _pendingDiscardOrderId.dispose();
    super.dispose();
  }

  void _parkCurrentOrder(CartBloc bloc) {
    final trimmed = _noteController.text.trim();
    bloc.add(CartOrderParked(note: trimmed.isEmpty ? null : trimmed));
    _noteController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final bloc = context.read<CartBloc>();
        final hasActiveItems = !state.isEmpty;

        return SlideOverDrawer(
          title: 'Held Orders',
          onClose: widget.onClose,
          footer: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Active Register: ${widget.registerLabel}',
                  key: const ValueKey<String>('held-orders-register-footer'),
                  style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: Spacing.sm),
              Text(
                '${state.heldOrdersCount} held',
                key: const ValueKey<String>('held-orders-count-badge'),
                style: PosTypography.labelMd.copyWith(
                  color: PosColors.onSurface,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const Text('Hold Current Order', style: PosTypography.titleMd),
                    const SizedBox(height: Spacing.xs),
                    TextField(
                      key: const ValueKey<String>('held-orders-note-field'),
                      controller: _noteController,
                      enabled: hasActiveItems,
                      scrollPadding: const EdgeInsets.only(bottom: 96),
                      decoration: const InputDecoration(
                        labelText: 'Optional note',
                        hintText: 'e.g., Table 4 waiting for friend',
                      ),
                    ),
                    const SizedBox(height: Spacing.sm),
                    PrimaryButton(
                      key: const ValueKey<String>('held-orders-hold-now-btn'),
                      label: 'Hold Now',
                      isEnabled: hasActiveItems,
                      enableTapGuard: false,
                      onPressed: hasActiveItems ? () => _parkCurrentOrder(bloc) : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: Spacing.md),
              if (state.heldOrders.isEmpty)
                const EmptyState(
                  icon: Icons.pause_circle_outline_rounded,
                  title: 'No held orders',
                  message:
                      'Park the current cart to assist the next customer without losing items.',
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
    required this.isConfirmingDiscard,
    required this.onResume,
    required this.onRequestDiscard,
    required this.onCancelDiscard,
    required this.onConfirmDiscard,
  });

  final Order order;
  final bool isConfirmingDiscard;
  final VoidCallback onResume;
  final VoidCallback onRequestDiscard;
  final VoidCallback onCancelDiscard;
  final VoidCallback onConfirmDiscard;

  @override
  Widget build(BuildContext context) {
    final note = order.note;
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
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(displayReceiptNumber, style: PosTypography.monoSm),
              CurrencyText(amountMinor: order.totalMinor, style: PosTypography.titleMd),
            ],
          ),
          if (note != null && note.isNotEmpty) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            Text(note, style: PosTypography.bodyMd.copyWith(color: PosColors.onSurface)),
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
