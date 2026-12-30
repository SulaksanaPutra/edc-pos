import 'dart:async';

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
import 'package:pos/core/ui/primitives/smooth_step_switcher.dart';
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
    return SlideOverDrawer.present<void>(
      context: context,
      closeSemanticLabel: 'Close Held Orders',
      builder: (routeContext) => BlocProvider<CartBloc>.value(
        value: cartBloc,
        child: HeldOrdersDrawer(onClose: () => Navigator.of(routeContext).maybePop()),
      ),
    );
  }

  @override
  State<HeldOrdersDrawer> createState() => _HeldOrdersDrawerState();
}

class _HeldOrdersDrawerState extends State<HeldOrdersDrawer> {
  final ValueNotifier<String?> _pendingDiscardOrderId = ValueNotifier<String?>(null);
  final ValueNotifier<Set<String>> _exitingOrderIds = ValueNotifier<Set<String>>(<String>{});
  final Map<String, Timer> _exitTimers = <String, Timer>{};

  void _animateOutAndDispatch({required String orderId, required VoidCallback onComplete}) {
    if (_exitingOrderIds.value.contains(orderId)) {
      return;
    }
    if (_pendingDiscardOrderId.value == orderId) {
      _pendingDiscardOrderId.value = null;
    }
    _exitingOrderIds.value = <String>{..._exitingOrderIds.value, orderId};
    _exitTimers[orderId]?.cancel();
    _exitTimers[orderId] = Timer(Motion.surfaceExit, () {
      _exitTimers.remove(orderId);
      if (!mounted) {
        return;
      }
      final nextExiting = <String>{..._exitingOrderIds.value}..remove(orderId);
      _exitingOrderIds.value = nextExiting;
      onComplete();
    });
  }

  @override
  void dispose() {
    for (final timer in _exitTimers.values) {
      timer.cancel();
    }
    _exitTimers.clear();
    _pendingDiscardOrderId.dispose();
    _exitingOrderIds.dispose();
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

        final isEmpty = state.heldOrders.isEmpty;

        return SlideOverDrawer(
          title: title,
          onClose: widget.onClose,
          fillViewport: isEmpty,
          child: SmoothStepSwitcher(
            animateSize: false,
            slide: false,
            alignment: isEmpty ? Alignment.center : Alignment.topCenter,
            child: isEmpty
                ? const EmptyState(
                    key: ValueKey<String>('held-orders-empty'),
                    icon: LucideIcons.circlePause,
                    title: 'No held orders',
                    message: 'Use Hold Order on the register to save a cart for later.',
                  )
                : ValueListenableBuilder<String?>(
                    key: const ValueKey<String>('held-orders-list'),
                    valueListenable: _pendingDiscardOrderId,
                    builder: (context, pendingDiscardId, _) {
                      return ValueListenableBuilder<Set<String>>(
                        valueListenable: _exitingOrderIds,
                        builder: (context, exitingIds, _) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              for (var index = 0; index < state.heldOrders.length; index++)
                                _AnimatedHeldOrderItem(
                                  key: ValueKey<String>(
                                    'held-order-item-${state.heldOrders[index].id}',
                                  ),
                                  isExiting: exitingIds.contains(state.heldOrders[index].id),
                                  hasTopGap: index > 0,
                                  child: _HeldOrderCard(
                                    order: state.heldOrders[index],
                                    items:
                                        state.heldOrderItems[state.heldOrders[index].id] ??
                                        const <OrderLineItem>[],
                                    isConfirmingDiscard:
                                        pendingDiscardId == state.heldOrders[index].id,
                                    onResume: () {
                                      final targetId = state.heldOrders[index].id;
                                      _animateOutAndDispatch(
                                        orderId: targetId,
                                        onComplete: () => bloc.add(CartHeldOrderResumed(targetId)),
                                      );
                                    },
                                    onRequestDiscard: () =>
                                        _pendingDiscardOrderId.value = state.heldOrders[index].id,
                                    onCancelDiscard: () => _pendingDiscardOrderId.value = null,
                                    onConfirmDiscard: () {
                                      final targetId = state.heldOrders[index].id;
                                      _animateOutAndDispatch(
                                        orderId: targetId,
                                        onComplete: () =>
                                            bloc.add(CartHeldOrderDiscarded(targetId)),
                                      );
                                    },
                                  ),
                                ),
                            ],
                          );
                        },
                      );
                    },
                  ),
          ),
        );
      },
    );
  }
}

class _AnimatedHeldOrderItem extends StatelessWidget {
  const _AnimatedHeldOrderItem({
    required this.isExiting,
    required this.hasTopGap,
    required this.child,
    super.key,
  });

  final bool isExiting;
  final bool hasTopGap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedAlign(
        alignment: Alignment.topCenter,
        heightFactor: isExiting ? 0 : 1,
        duration: Motion.surfaceExit,
        curve: Motion.surfaceExitCurve,
        child: AnimatedSlide(
          offset: isExiting ? const Offset(0.08, 0) : Offset.zero,
          duration: Motion.surfaceExit,
          curve: Motion.surfaceExitCurve,
          child: AnimatedOpacity(
            opacity: isExiting ? 0 : 1,
            duration: Motion.surfaceExit,
            curve: Motion.surfaceExitCurve,
            child: IgnorePointer(
              ignoring: isExiting,
              child: Padding(
                padding: hasTopGap ? const EdgeInsets.only(top: Spacing.sm) : EdgeInsets.zero,
                child: child,
              ),
            ),
          ),
        ),
      ),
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
              CurrencyText(amountMinor: order.totalMinor.minor, style: PosTypography.titleMd),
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
                unitPriceMinor: items[index].unitPriceMinor.minor,
                quantity: items[index].quantity,
                lineTotalMinor: items[index].lineTotalMinor.minor,
                customNote: items[index].customNote,
              ),
            ],
            const Divider(height: 1, color: PosColors.outlineVariant),
          ],
          const SizedBox(height: Spacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final animationsDisabled = MediaQuery.disableAnimationsOf(context);
              final morphDuration = animationsDisabled ? Duration.zero : Motion.surfaceEnter;
              final gapWidth = isConfirmingDiscard ? Spacing.xs : Spacing.sm;
              final halfWidth = ((constraints.maxWidth - Spacing.xs) / 2).clamp(
                108.0,
                double.infinity,
              );
              final leftWidth = isConfirmingDiscard ? halfWidth : 108.0;

              return Row(
                children: <Widget>[
                  AnimatedContainer(
                    duration: morphDuration,
                    curve: Motion.surfaceEnterCurve,
                    width: leftWidth,
                    child: Stack(
                      children: <Widget>[
                        SecondaryButton(
                          isExpanded: true,
                          label: isConfirmingDiscard ? 'Keep' : 'Discard',
                          onPressed: isConfirmingDiscard ? onCancelDiscard : onRequestDiscard,
                        ),
                        Positioned.fill(
                          child: Listener(
                            key: ValueKey<String>(
                              isConfirmingDiscard
                                  ? 'held-order-cancel-discard-${order.id}'
                                  : 'held-order-discard-${order.id}',
                            ),
                            behavior: HitTestBehavior.translucent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedContainer(
                    duration: morphDuration,
                    curve: Motion.surfaceEnterCurve,
                    width: gapWidth,
                  ),
                  Expanded(
                    child: Stack(
                      children: <Widget>[
                        PrimaryButton(
                          label: isConfirmingDiscard ? 'Confirm Discard' : 'Resume Order',
                          enableTapGuard: false,
                          onPressed: isConfirmingDiscard ? onConfirmDiscard : onResume,
                        ),
                        Positioned.fill(
                          child: Listener(
                            key: ValueKey<String>(
                              isConfirmingDiscard
                                  ? 'held-order-confirm-discard-${order.id}'
                                  : 'held-order-resume-${order.id}',
                            ),
                            behavior: HitTestBehavior.translucent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
