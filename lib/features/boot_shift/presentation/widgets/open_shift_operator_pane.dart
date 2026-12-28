import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/opening_float_card.dart';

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
    final errorText = state.errorMessage;

    return SurfaceCard(
      padding: const EdgeInsets.all(Spacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('Open Shift', style: PosTypography.headlineLg),
          const SizedBox(height: Spacing.xs),
          Text(
            'Verify your profile and starting drawer float to begin.',
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          const SizedBox(height: Spacing.section),
          Text(
            'OPERATOR',
            style: PosTypography.labelSm.copyWith(
              color: PosColors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: Spacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<Operator>(
                  key: const ValueKey<String>('operator-dropdown'),
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(borderRadius: Radii.controlRadius),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: Spacing.md,
                      vertical: Spacing.sm,
                    ),
                  ),
                  items: <DropdownMenuItem<Operator>>[
                    for (final op in state.operators)
                      DropdownMenuItem<Operator>(
                        value: op,
                        child: Text(
                          op.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: PosTypography.bodyMd,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      onSelectOperator(value);
                    }
                  },
                ),
              ),
              const SizedBox(width: Spacing.sm),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  key: const ValueKey<String>('operator-badge-scan-btn'),
                  tooltip: 'Scan staff badge QR',
                  style: IconButton.styleFrom(
                    backgroundColor: PosColors.primaryContainer,
                    foregroundColor: PosColors.onPrimaryContainer,
                    shape: const RoundedRectangleBorder(borderRadius: Radii.controlRadius),
                  ),
                  icon: const Icon(LucideIcons.scanQrCode),
                  onPressed: onScanBadge,
                ),
              ),
            ],
          ),
          const SizedBox(height: Spacing.xl),
          OpeningFloatCard(
            openingFloatMinor: state.openingFloatMinor,
            defaultFloatMinor: state.defaultFloatMinor,
            priorDropMinor: state.effectivePriorDropMinor,
            onSelectDefault: onSelectDefaultFloat,
            onSelectPriorDrop: onSelectPriorDropFloat,
            onCustomFloatChanged: onCustomFloatChanged,
          ),
          if (errorText != null) ...<Widget>[
            const SizedBox(height: Spacing.lg),
            CalloutBanner(tone: CalloutTone.critical, title: errorText, isLiveRegion: true),
          ],
          if (onGuestSelfCheckout case final VoidCallback onGuest) ...<Widget>[
            const SizedBox(height: Spacing.lg),
            const Divider(height: 1, color: PosColors.outlineVariant),
            const SizedBox(height: Spacing.md),
            SecondaryButton(
              key: const ValueKey<String>('guest-self-checkout-cta'),
              label: 'Continue as Guest (Self-Checkout)',
              leadingIcon: LucideIcons.shoppingBag,
              isExpanded: true,
              onPressed: state.isSubmitting ? null : onGuest,
            ),
          ],
        ],
      ),
    );
  }
}
