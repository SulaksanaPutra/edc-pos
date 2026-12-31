import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/notice_text.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_icon_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/opening_float_card.dart';
import 'package:pos/features/boot_shift/presentation/widgets/operator_select_field.dart';

class OpenShiftOperatorPane extends StatelessWidget {
  const OpenShiftOperatorPane({
    required this.state,
    required this.onSelectOperator,
    required this.onScanBadge,
    required this.onSelectDefaultFloat,
    required this.onSelectPriorDropFloat,
    required this.onCustomFloatChanged,
    this.onGuestSelfCheckout,
    super.key,
  });

  final OpenShiftState state;
  final ValueChanged<Operator> onSelectOperator;
  final VoidCallback onScanBadge;
  final VoidCallback onSelectDefaultFloat;
  final VoidCallback onSelectPriorDropFloat;
  final ValueChanged<int> onCustomFloatChanged;
  final VoidCallback? onGuestSelfCheckout;

  @override
  Widget build(BuildContext context) {
    final selected = state.selectedOperator;
    final errorText = context.strings.notices.maybeText(state.errorMessage);

    return PosSurfaceCard(
      padding: const EdgeInsets.all(Spacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(context.strings.bootShift.openShift, style: PosTypography.headlineLg),
          const SizedBox(height: Spacing.xs),
          Text(
            context.strings.bootShift.openShiftSubtitle,
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          const SizedBox(height: Spacing.section),
          Text(
            context.strings.bootShift.operatorCaption,
            style: PosTypography.labelSm.copyWith(
              color: PosColors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: OperatorSelectField(
                  key: const ValueKey<String>('operator-dropdown'),
                  operators: state.operators,
                  selected: selected,
                  onSelected: onSelectOperator,
                ),
              ),
              const SizedBox(width: Spacing.sm),
              SizedBox(
                width: 48,
                height: 48,
                child: PosIconButton(
                  key: const ValueKey<String>('operator-badge-scan-btn'),
                  tooltip: context.strings.bootShift.scanBadge,
                  backgroundColor: PosColors.primaryContainer,
                  foregroundColor: PosColors.onPrimaryContainer,
                  borderRadius: Radii.controlRadius,
                  icon: LucideIcons.scanQrCode,
                  onPressed: onScanBadge,
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.xl),
          OpeningFloatCard(
            openingFloatMinor: state.openingFloatMinor,
            defaultFloatMinor: state.defaultFloatMinor,
            priorDropMinor: state.priorDropMinor,
            onSelectDefault: onSelectDefaultFloat,
            onSelectPriorDrop: onSelectPriorDropFloat,
            onCustomFloatChanged: onCustomFloatChanged,
          ),
          if (errorText != null) ...<Widget>[
            const SizedBox(height: Spacing.lg),
            PosCalloutBanner(tone: CalloutTone.critical, title: errorText, isLiveRegion: true),
          ],
          if (onGuestSelfCheckout case final VoidCallback onGuest) ...<Widget>[
            const SizedBox(height: Spacing.lg),
            const Divider(height: 1, color: PosColors.outlineVariant),
            const SizedBox(height: Spacing.md),
            PosSecondaryButton(
              key: const ValueKey<String>('guest-self-checkout-cta'),
              label: context.strings.bootShift.continueAsGuest,
              isExpanded: true,
              onPressed: state.isSubmitting ? null : onGuest,
            ),
          ],
        ],
      ),
    );
  }
}
