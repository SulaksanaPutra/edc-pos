import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/opening_float_card.dart';
import 'package:flutter/material.dart';

/// Left pane of Screen 01A holding operator selector, badge scan button, and float card.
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

    return AegisSurfaceCard(
      padding: const EdgeInsets.all(AegisSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('Open Shift', style: AegisTypography.headlineLg),
          const SizedBox(height: AegisSpacing.xs),
          Text(
            'Verify your profile and starting drawer float to begin.',
            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
          ),
          const SizedBox(height: AegisSpacing.section),
          Text(
            'OPERATOR',
            style: AegisTypography.labelSm.copyWith(
              color: AegisColors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: AegisSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<Operator>(
                  key: const ValueKey<String>('operator-dropdown'),
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(borderRadius: AegisRadii.controlRadius),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AegisSpacing.md,
                      vertical: AegisSpacing.sm,
                    ),
                  ),
                  items: <DropdownMenuItem<Operator>>[
                    for (final op in state.operators)
                      DropdownMenuItem<Operator>(
                        value: op,
                        child: Text(
                          op.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: AegisTypography.bodyMd,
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
              const SizedBox(width: AegisSpacing.sm),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  key: const ValueKey<String>('operator-badge-scan-btn'),
                  tooltip: 'Scan staff badge QR',
                  style: IconButton.styleFrom(
                    backgroundColor: AegisColors.primaryContainer,
                    foregroundColor: AegisColors.onPrimaryContainer,
                    shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  onPressed: onScanBadge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AegisSpacing.xl),
          OpeningFloatCard(
            openingFloatMinor: state.openingFloatMinor,
            defaultFloatMinor: state.defaultFloatMinor,
            priorDropMinor: state.effectivePriorDropMinor,
            onSelectDefault: onSelectDefaultFloat,
            onSelectPriorDrop: onSelectPriorDropFloat,
            onCustomFloatChanged: onCustomFloatChanged,
          ),
          if (errorText != null) ...<Widget>[
            const SizedBox(height: AegisSpacing.lg),
            AegisCalloutBanner(
              tone: AegisCalloutTone.critical,
              title: errorText,
              isLiveRegion: true,
            ),
          ],
          if (onGuestSelfCheckout case final VoidCallback onGuest) ...<Widget>[
            const SizedBox(height: AegisSpacing.lg),
            const Divider(height: 1, color: AegisColors.outlineVariant),
            const SizedBox(height: AegisSpacing.md),
            AegisSecondaryButton(
              key: const ValueKey<String>('guest-self-checkout-cta'),
              label: 'Continue as Guest (Self-Checkout)',
              leadingIcon: Icons.shopping_bag_outlined,
              isExpanded: true,
              onPressed: state.isSubmitting ? null : onGuest,
            ),
          ],
        ],
      ),
    );
  }
}
