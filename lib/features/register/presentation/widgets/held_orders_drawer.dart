import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/held_order_card.dart';

class HeldOrdersDrawer extends StatefulWidget {
  const HeldOrdersDrawer({super.key, this.onClose});

  final VoidCallback? onClose;

  static Future<void> show({required BuildContext context, required CartBloc cartBloc}) {
    return PosSlideOverDrawer.present<void>(
      context: context,
      closeSemanticLabel: context.strings.register.closeHeldOrders,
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
            ? context.strings.register.heldOrdersCount(state.heldOrdersCount)
            : context.strings.register.heldOrders;

        final isEmpty = state.heldOrders.isEmpty;

        return PosSlideOverDrawer(
          title: title,
          onClose: widget.onClose,
          fillViewport: isEmpty,
          child: PosSmoothStepSwitcher(
            animateSize: false,
            slide: false,
            alignment: isEmpty ? Alignment.center : Alignment.topCenter,
            child: isEmpty
                ? PosEmptyState(
                    key: const ValueKey<String>('held-orders-empty'),
                    icon: LucideIcons.circlePause,
                    title: context.strings.register.noHeldTitle,
                    message: context.strings.register.noHeldMessage,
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
                                  child: HeldOrderCard(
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
                                        onComplete: () {
                                          bloc.add(CartHeldOrderResumed(targetId));
                                          widget.onClose?.call();
                                        },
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
