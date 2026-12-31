import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';

class SplitLegCard extends StatelessWidget {
  const SplitLegCard({
    required this.leg,
    required this.title,
    required this.isUnavailable,
    required this.onRemove,
    super.key,
  });

  final StagedTenderLeg leg;
  final String title;
  final bool isUnavailable;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return PosInsetContainer(
      hasBorder: true,
      padding: const EdgeInsets.symmetric(horizontal: Spacing.md, vertical: Spacing.sm),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  isUnavailable ? context.strings.payment.unavailableTitle(title) : title,
                  style: PosTypography.labelMd.copyWith(
                    color: isUnavailable
                        ? PosColors.onWarningContainer
                        : PosColors.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: Spacing.xs),
                PosCurrencyText(
                  key: ValueKey<String>('leg-amount-${leg.id}'),
                  amountMinor: leg.amountMinor,
                  style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                ),
              ],
            ),
          ),
          PosIconButton(
            key: ValueKey<String>('remove-leg-${leg.id}'),
            tooltip: context.strings.payment.removeNamed(title),
            onPressed: onRemove,
            icon: LucideIcons.trash2,
            color: PosColors.onSurface,
          ),
        ],
      ),
    );
  }
}
