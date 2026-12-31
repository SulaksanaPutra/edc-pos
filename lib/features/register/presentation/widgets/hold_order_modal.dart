import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_empty_state.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_text_field.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/register/presentation/widgets/order_line_summary_row.dart';

class HoldOrderModal extends StatefulWidget {
  const HoldOrderModal({required this.orderNumber, super.key, this.onConfirmed, this.onClose});

  final String orderNumber;
  final VoidCallback? onConfirmed;
  final VoidCallback? onClose;

  static Future<void> show({
    required BuildContext context,
    required CartBloc cartBloc,
    required String orderNumber,
    VoidCallback? onConfirmed,
  }) {
    return PosModalSheet.present<void>(
      context: context,
      builder: (dialogContext) => BlocProvider<CartBloc>.value(
        value: cartBloc,
        child: HoldOrderModal(
          orderNumber: orderNumber,
          onConfirmed: onConfirmed,
          onClose: () => Navigator.of(dialogContext).maybePop(),
        ),
      ),
    );
  }

  @override
  State<HoldOrderModal> createState() => _HoldOrderModalState();
}

class _HoldOrderModalState extends State<HoldOrderModal> {
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _confirmHold(CartBloc bloc) {
    final trimmed = _noteController.text.trim();
    final cleanedOrderNumber = widget.orderNumber.replaceFirst(RegExp('^#'), '').trim();
    bloc.add(
      CartOrderParked(
        note: trimmed.isEmpty ? null : trimmed,
        orderNumber: cleanedOrderNumber.isEmpty ? null : cleanedOrderNumber,
      ),
    );
    widget.onConfirmed?.call();
    widget.onClose?.call();
  }

  @override
  Widget build(BuildContext context) {
    final displayOrderNumber = widget.orderNumber.startsWith('#')
        ? widget.orderNumber.substring(1)
        : widget.orderNumber;

    return BlocBuilder<CartBloc, CartState>(
      builder: (context, state) {
        final bloc = context.read<CartBloc>();
        final hasItems = !state.isEmpty;
        final itemCount = state.totalQuantity;
        final itemCountLabel = context.strings.register.itemCount(itemCount);

        return PosModalSheet(
          maxWidth: 480,
          title: context.strings.register.holdOrder,
          onClose: widget.onClose,
          footer: Row(
            children: <Widget>[
              PosSecondaryButton(
                key: const ValueKey<String>('hold-order-cancel-btn'),
                label: context.strings.common.cancel,
                onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
              ),
              const SizedBox(width: Spacing.sm),
              Expanded(
                child: PosPrimaryButton(
                  key: const ValueKey<String>('hold-order-confirm-btn'),
                  label: context.strings.register.holdOrder,
                  isEnabled: hasItems,
                  enableTapGuard: false,
                  onPressed: hasItems ? () => _confirmHold(bloc) : null,
                ),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (!hasItems)
                PosEmptyState(
                  icon: LucideIcons.shoppingBag,
                  title: context.strings.register.cartEmptyTitle,
                  message: context.strings.register.cartEmptyMessage,
                )
              else ...<Widget>[
                PosInsetContainer(
                  hasBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              displayOrderNumber,
                              key: const ValueKey<String>('hold-order-number'),
                              style: PosTypography.monoSm.copyWith(color: PosColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: Spacing.sm),
                          Text(
                            itemCountLabel,
                            style: PosTypography.labelMd.copyWith(
                              color: PosColors.onSurfaceVariant,
                              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Spacing.sm),
                      const Divider(height: 1, color: PosColors.outlineVariant),
                      for (var index = 0; index < state.items.length; index++) ...<Widget>[
                        if (index > 0) const Divider(height: 1, color: PosColors.outlineVariant),
                        OrderLineSummaryRow(
                          name: context.strings.register.itemName(
                            state.items[index].sku,
                            state.items[index].name,
                          ),
                          unitPriceMinor: state.items[index].unitPriceMinor,
                          quantity: state.items[index].quantity,
                          lineTotalMinor: state.items[index].lineTotalMinor,
                          customNote: state.items[index].customNote,
                        ),
                      ],
                      const Divider(height: 1, color: PosColors.outlineVariant),
                      const SizedBox(height: Spacing.sm),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            context.strings.common.total,
                            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                          ),
                          PosCurrencyText(
                            amountMinor: state.totalMinor,
                            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Spacing.md),
                PosTextField(
                  key: const ValueKey<String>('hold-order-note-field'),
                  controller: _noteController,
                  labelText: context.strings.register.optionalNote,
                  hintText: context.strings.register.holdNoteHint,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _confirmHold(bloc),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
