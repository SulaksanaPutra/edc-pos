import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/cart_footer_action_capability.dart';
import 'package:pos/core/capabilities/contracts/cart_header_action_capability.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_count_badge.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/held_orders_drawer.dart';
import 'package:pos/features/register/presentation/widgets/hold_order_modal.dart';

final class HeldOrdersCapability implements CartHeaderActionCapability, CartFooterActionCapability {
  const HeldOrdersCapability();

  @override
  String get id => 'held_orders';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{AccessMode.cashierAdmin};

  @override
  bool isVisible(RegisterCapabilityContext context) => !context.accessMode.isSelfCheckout;

  @override
  Widget buildTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    return BlocSelector<CartBloc, CartState, int>(
      selector: (state) => state.heldOrdersCount,
      builder: (context, heldOrdersCount) {
        return PosPressable(
          key: const ValueKey<String>('cart-held-badge-trigger'),
          semanticLabel: context.strings.register.openHeldOrders(heldOrdersCount),
          onTap: () => unawaited(
            HeldOrdersDrawer.show(context: context, cartBloc: context.read<CartBloc>()),
          ),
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
        );
      },
    );
  }

  @override
  Widget buildAction(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    return BlocSelector<CartBloc, CartState, bool>(
      selector: (state) => !state.isEmpty,
      builder: (context, hasItems) {
        return PosSecondaryButton(
          key: const ValueKey<String>('cart-hold-order-btn'),
          label: capabilityContext.copy.holdOrderLabel,
          isEnabled: hasItems,
          isExpanded: true,
          onPressed: hasItems
              ? () => unawaited(
                  HoldOrderModal.show(
                    context: context,
                    cartBloc: context.read<CartBloc>(),
                    orderNumber: capabilityContext.orderNumber,
                    onConfirmed: capabilityContext.onOrderNumberConsumed,
                  ),
                )
              : null,
        );
      },
    );
  }
}
