import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_slide_over_drawer.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Canonical Screen 02F Held Orders slide-over drawer (`#50`).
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
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;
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
        barrierColor: AegisColors.scrim,
        transitionDuration: AegisMotion.surfaceEnter,
        pageBuilder: (dialogContext, _, _) => buildRoute(dialogContext),
      );
    }
    return Navigator.of(
      context,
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

        return AegisSlideOverDrawer(
          title: 'Held Orders',
          trailing: Container(
            key: const ValueKey<String>('held-orders-count-badge'),
            padding: const EdgeInsets.symmetric(
              horizontal: AegisSpacing.sm,
              vertical: AegisSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: state.heldOrdersCount > 0 ? AegisColors.warning : AegisColors.primary,
              borderRadius: AegisRadii.pillRadius,
            ),
            child: Text(
              '${state.heldOrdersCount} held',
              style: AegisTypography.labelMd.copyWith(
                color: AegisColors.onPrimary,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ),
          onClose: widget.onClose,
          footer: Text(
            'Active Register: ${widget.registerLabel}',
            key: const ValueKey<String>('held-orders-register-footer'),
            style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AegisSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      'Hold Current Order ${widget.currentOrderNumber}',
                      style: AegisTypography.titleMd,
                    ),
                    const SizedBox(height: AegisSpacing.xs),
                    TextField(
                      key: const ValueKey<String>('held-orders-note-field'),
                      controller: _noteController,
                      enabled: hasActiveItems,
                      decoration: const InputDecoration(
                        labelText: 'Optional note',
                        hintText: 'e.g., Table 4 waiting for friend',
                      ),
                    ),
                    const SizedBox(height: AegisSpacing.sm),
                    AegisPrimaryButton(
                      key: const ValueKey<String>('held-orders-hold-now-btn'),
                      label: 'Hold Now',
                      isEnabled: hasActiveItems,
                      enableTapGuard: false,
                      onPressed: hasActiveItems ? () => _parkCurrentOrder(bloc) : null,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AegisSpacing.md),
              if (state.heldOrders.isEmpty)
                const _EmptyHeldOrdersState()
              else
                ValueListenableBuilder<String?>(
                  valueListenable: _pendingDiscardOrderId,
                  builder: (context, pendingDiscardId, _) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        for (var index = 0; index < state.heldOrders.length; index++) ...<Widget>[
                          if (index > 0) const SizedBox(height: AegisSpacing.sm),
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

    return AegisInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(order.receiptNumber, style: AegisTypography.monoSm),
              AegisCurrencyText(amountMinor: order.totalMinor, style: AegisTypography.titleMd),
            ],
          ),
          if (note != null && note.isNotEmpty) ...<Widget>[
            const SizedBox(height: AegisSpacing.xs),
            Text(note, style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurface)),
          ],
          const SizedBox(height: AegisSpacing.sm),
          if (isConfirmingDiscard)
            Row(
              children: <Widget>[
                Expanded(
                  child: AegisSecondaryButton(
                    key: ValueKey<String>('held-order-cancel-discard-${order.id}'),
                    label: 'Keep',
                    onPressed: onCancelDiscard,
                  ),
                ),
                const SizedBox(width: AegisSpacing.xs),
                Expanded(
                  child: AegisPrimaryButton(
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
                AegisSecondaryButton(
                  key: ValueKey<String>('held-order-discard-${order.id}'),
                  label: 'Discard',
                  onPressed: onRequestDiscard,
                ),
                const SizedBox(width: AegisSpacing.sm),
                Expanded(
                  child: AegisPrimaryButton(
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

class _EmptyHeldOrdersState extends StatelessWidget {
  const _EmptyHeldOrdersState();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(AegisSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            AegisIconBadge(
              icon: Icons.pause_circle_outline_rounded,
              tone: AegisIconBadgeTone.neutralSubtle,
              size: AegisIconBadgeSize.xl,
              shape: AegisIconBadgeShape.circle,
            ),
            SizedBox(height: AegisSpacing.md),
            Text('No held orders', style: AegisTypography.titleMd, textAlign: TextAlign.center),
            SizedBox(height: AegisSpacing.xs),
            Text(
              'Park the current cart to assist the next customer without losing items.',
              style: AegisTypography.bodyMd,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
