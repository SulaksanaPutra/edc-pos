import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_amount_entry_form.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_filter_chip.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_pressable.dart';
import 'package:pos/core/ui/store_money_scope.dart';

class OpeningFloatCard extends StatelessWidget {
  const OpeningFloatCard({
    required this.openingFloatMinor,
    required this.defaultFloatMinor,
    required this.priorDropMinor,
    required this.onSelectDefault,
    required this.onSelectPriorDrop,
    required this.onCustomFloatChanged,
    super.key,
  });

  final int openingFloatMinor;
  final int defaultFloatMinor;
  final int? priorDropMinor;
  final VoidCallback onSelectDefault;
  final VoidCallback onSelectPriorDrop;
  final ValueChanged<int> onCustomFloatChanged;

  Future<void> _openCustomFloatSheet(BuildContext context) async {
    final updated = await PosModalSheet.show<int>(
      context: context,
      title: context.strings.bootShift.editFloat,
      maxWidth: 480,
      child: PosAmountEntryForm(
        initialAmountMinor: openingFloatMinor,
        fieldKey: const ValueKey<String>('custom-float-input'),
        applyKey: const ValueKey<String>('custom-float-apply'),
        labelText: context.strings.bootShift.floatField,
        invalidMessage: context.strings.bootShift.floatInvalid,
        applyLabel: context.strings.bootShift.applyFloat,
      ),
    );
    if (updated != null && updated >= 0) {
      onCustomFloatChanged(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDefaultSelected = openingFloatMinor == defaultFloatMinor;
    final hasPriorDrop = priorDropMinor != null;
    final isPriorDropSelected =
        hasPriorDrop && !isDefaultSelected && openingFloatMinor == priorDropMinor;

    return PosInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            context.strings.bootShift.floatCaption,
            style: PosTypography.labelSm.copyWith(
              color: PosColors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          SizedBox(height: Spacing.sm),
          PosPressable(
            key: const ValueKey<String>('opening-float-edit-tap'),
            semanticLabel: context.strings.bootShift.editFloatAmount,
            borderRadius: Radii.smRadius,
            onTap: () => _openCustomFloatSheet(context),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: Spacing.xs),
                child: Row(
                  children: <Widget>[
                    Expanded(
                      child: PosCurrencyText(
                        amountMinor: openingFloatMinor,
                        style: PosTypography.headlineLg,
                      ),
                    ),
                    Icon(LucideIcons.pencil, size: PosIconSize.md, color: PosColors.primary),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: Spacing.md),
          Wrap(
            spacing: Spacing.sm,
            runSpacing: Spacing.sm,
            children: <Widget>[
              PosFilterChip(
                key: const ValueKey<String>('float-preset-default'),
                label: context.strings.bootShift.defaultFloat(
                  context.formatMoney(defaultFloatMinor),
                ),
                selected: isDefaultSelected,
                size: PosFilterChipSize.compact,
                onSelected: (_) => onSelectDefault(),
              ),
              PosFilterChip(
                key: const ValueKey<String>('float-preset-prior-drop'),
                label: context.strings.bootShift.priorDrop,
                selected: isPriorDropSelected,
                size: PosFilterChipSize.compact,
                onSelected: hasPriorDrop ? (_) => onSelectPriorDrop() : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
