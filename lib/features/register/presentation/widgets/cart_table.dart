import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/core/ui/primitives/pos_text_button.dart';
import 'package:pos/domain/entities/cart_table_scene.dart';
import 'package:pos/features/register/application/cart_table_layout.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_table_state.dart';
import 'package:pos/features/register/presentation/widgets/cart_all_items_panel.dart';
import 'package:pos/features/register/presentation/widgets/cart_items_list.dart';
import 'package:pos/features/register/presentation/widgets/cart_table_item_badge.dart';
import 'package:pos/features/register/presentation/widgets/cart_table_item_popover.dart';
import 'package:pos/features/register/presentation/widgets/cart_table_item_view.dart';

class CartTable extends StatefulWidget {
  const CartTable({super.key});

  @override
  State<CartTable> createState() => _CartTableState();
}

class _CartTableState extends State<CartTable> {
  @override
  void initState() {
    super.initState();
    context.read<CartTableBloc>().add(const CartTableLoadRequested());
  }

  void _openAllItems(BuildContext context) {
    final bloc = context.read<CartBloc>();
    unawaited(
      PosSlideOverDrawer.show<void>(
        context: context,
        title: context.strings.register.allItems,
        padding: EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.xs),
        child: BlocProvider<CartBloc>.value(value: bloc, child: const CartAllItemsPanel()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);
    return BlocBuilder<CartTableBloc, CartTableState>(
      builder: (context, tableState) {
        final scene = tableState.scene;
        if (!isTablet || scene == null) {
          return const CartItemsList();
        }
        return LayoutBuilder(
          builder: (context, constraints) => BlocBuilder<CartBloc, CartState>(
            buildWhen: (previous, current) => previous.items != current.items,
            builder: (context, state) {
              final layout = CartTableLayout.arrange(
                scene: scene,
                viewport: constraints.biggest,
                lines: <CartTableLine>[
                  for (final line in state.items) (id: line.id, sku: line.sku),
                ],
              );
              if (layout == null) {
                return const CartItemsList();
              }
              return _TableView(
                scene: scene,
                layout: layout,
                items: state.items,
                onOpenAllItems: () => _openAllItems(context),
              );
            },
          ),
        );
      },
    );
  }
}

class _TableView extends StatelessWidget {
  const _TableView({
    required this.scene,
    required this.layout,
    required this.items,
    required this.onOpenAllItems,
  });

  final CartTableScene scene;
  final CartTableLayout layout;
  final List<CartLineItem> items;
  final VoidCallback onOpenAllItems;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.register;
    final linesById = <String, CartLineItem>{for (final line in items) line.id: line};
    final hiddenCount = items.length - layout.placements.length;
    final duration = MediaQuery.disableAnimationsOf(context) ? Duration.zero : Motion.surfaceEnter;

    return ClipRect(
      child: Stack(
        key: const ValueKey<String>('cart-table'),
        children: <Widget>[
          Positioned.fromRect(
            rect: layout.table,
            child: ExcludeSemantics(
              child: Image.network(
                scene.tableImageUrl,
                fit: BoxFit.fill,
                errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
              ),
            ),
          ),
          for (final placement in layout.placements)
            if (linesById[placement.lineId] case final line?)
              AnimatedPositioned(
                key: ValueKey<String>('cart-table-item-${line.id}'),
                left: placement.rect.left,
                top: placement.rect.top,
                width: placement.rect.width,
                height: placement.rect.height,
                duration: duration,
                curve: Motion.surfaceEnterCurve,
                child: CartTableItemView(
                  line: line,
                  imageUrl: scene.itemFor(line.sku)?.imageUrl,
                  onTap: (anchor) => CartTableItemPopover.open(
                    context: context,
                    anchorRect: anchor,
                    lineId: line.id,
                  ),
                ),
              ),
          for (final placement in layout.placements)
            if (linesById[placement.lineId] case final line?)
              AnimatedPositioned(
                key: ValueKey<String>('cart-table-badge-${line.id}'),
                left: placement.rect.left,
                top: placement.rect.top,
                width: placement.rect.width,
                duration: duration,
                curve: Motion.surfaceEnterCurve,
                child: CartTableItemBadge(line: line),
              ),
          Positioned(
            right: Spacing.sm,
            bottom: Spacing.xs,
            child: PosTextButton(
              key: const ValueKey<String>('cart-all-items-btn'),
              label: hiddenCount > 0 ? strings.moreItems(hiddenCount) : strings.allItems,
              onPressed: onOpenAllItems,
            ),
          ),
        ],
      ),
    );
  }
}
