import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/features/register/presentation/widgets/order_line_summary_row.dart';

class HeldOrderCard extends StatelessWidget {
  const HeldOrderCard({
    required this.order,
    required this.items,
    required this.isConfirmingDiscard,
    required this.onResume,
    required this.onRequestDiscard,
    required this.onCancelDiscard,
    required this.onConfirmDiscard,
    super.key,
  });

  final Order order;
  final List<OrderLineItem> items;
  final bool isConfirmingDiscard;
  final VoidCallback onResume;
  final VoidCallback onRequestDiscard;
  final VoidCallback onCancelDiscard;
  final VoidCallback onConfirmDiscard;

  @override
  Widget build(BuildContext context) {
    final note = order.note?.trim();
    final displayNote = note == 'Auto-parked on resume'
        ? context.strings.register.autoParkedNote
        : note;
    final hasCustomNote = note != null && note.isNotEmpty && note != 'Held Order';
    final displayReceiptNumber = order.receiptNumber.startsWith('#')
        ? order.receiptNumber.substring(1)
        : order.receiptNumber;

    return PosInsetContainer(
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
                      context.strings.register.heldAt(
                        DateTimeFormatter.formatTime(
                          DateTime.fromMillisecondsSinceEpoch(
                            order.createdAtServerMs,
                            isUtc: true,
                          ).toLocal(),
                        ),
                      ),
                      style: PosTypography.labelMd.copyWith(
                        color: PosColors.onSurfaceVariant,
                        fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: Spacing.sm),
              PosCurrencyText(amountMinor: order.totalMinor.minor, style: PosTypography.titleMd),
            ],
          ),
          if (hasCustomNote) ...<Widget>[
            const SizedBox(height: Spacing.xs),
            Text(
              displayNote ?? note,
              style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
            ),
          ],
          if (items.isNotEmpty) ...<Widget>[
            const SizedBox(height: Spacing.sm),
            const Divider(height: 1, color: PosColors.outlineVariant),
            for (var index = 0; index < items.length; index++) ...<Widget>[
              if (index > 0) const Divider(height: 1, color: PosColors.outlineVariant),
              OrderLineSummaryRow(
                name: context.strings.register.itemName(items[index].sku, items[index].name),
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
                        PosSecondaryButton(
                          isExpanded: true,
                          label: isConfirmingDiscard
                              ? context.strings.register.keep
                              : context.strings.register.discard,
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
                        PosPrimaryButton(
                          label: isConfirmingDiscard
                              ? context.strings.register.confirmDiscard
                              : context.strings.register.resumeOrder,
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
