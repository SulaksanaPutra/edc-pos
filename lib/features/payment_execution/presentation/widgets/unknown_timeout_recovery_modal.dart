import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 03C UNKNOWN_TIMEOUT blocking recovery modal (`#62`, `UI-03`).
class UnknownTimeoutRecoveryModal extends StatelessWidget {
  const UnknownTimeoutRecoveryModal({
    required this.orderReference,
    required this.paymentMethodLabel,
    required this.amountMinor,
    required this.attemptNumber,
    required this.maxAttempts,
    required this.retryingInSeconds,
    required this.canForceReversalInquiry,
    required this.onForceReversalInquiry,
    super.key,
  });

  final String orderReference;
  final String paymentMethodLabel;
  final int amountMinor;
  final int attemptNumber;
  final int maxAttempts;
  final int retryingInSeconds;
  final bool canForceReversalInquiry;
  final VoidCallback onForceReversalInquiry;

  @override
  Widget build(BuildContext context) {
    final safeMax = maxAttempts <= 0 ? 1 : maxAttempts;
    final progress = (attemptNumber / safeMax).clamp(0.0, 1.0);
    final statusLine = canForceReversalInquiry
        ? 'Automatic gateway inquiries exhausted · Attempt $attemptNumber of $safeMax'
        : 'Checking gateway status · Attempt $attemptNumber of $safeMax (retrying in ${retryingInSeconds}s)';

    return PopScope(
      canPop: false,
      child: AegisModalSheet(
        maxWidth: 480,
        isBlocking: true,
        title: 'Payment Status Unknown',
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const Center(
                child: AegisIconBadge(
                  icon: Icons.hourglass_top_rounded,
                  tone: AegisIconBadgeTone.warningSoft,
                  size: AegisIconBadgeSize.xl,
                  shape: AegisIconBadgeShape.circle,
                ),
              ),
              const SizedBox(height: AegisSpacing.md),
              const AegisCalloutBanner(
                key: ValueKey<String>('timeout-do-not-recharge-callout'),
                tone: AegisCalloutTone.warning,
                title: 'Do NOT charge the customer again.',
                message: 'We are verifying the original transaction with the payment gateway.',
                isLiveRegion: true,
              ),
              const SizedBox(height: AegisSpacing.md),
              LinearProgressIndicator(
                key: const ValueKey<String>('timeout-inquiry-progress'),
                value: progress,
                color: AegisColors.warning,
                backgroundColor: AegisColors.outlineVariant,
              ),
              const SizedBox(height: AegisSpacing.xs),
              Text(
                statusLine,
                key: const ValueKey<String>('timeout-status-line'),
                style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
              ),
              const SizedBox(height: AegisSpacing.md),
              AegisInsetContainer(
                hasBorder: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    _ReferenceRow(label: 'Order Ref', value: orderReference),
                    const SizedBox(height: AegisSpacing.xs),
                    _ReferenceRow(label: 'Method', value: paymentMethodLabel),
                    const SizedBox(height: AegisSpacing.xs),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            'Amount',
                            style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: AegisSpacing.xs),
                        AegisCurrencyText(
                          amountMinor: amountMinor,
                          style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AegisSpacing.md),
              AegisSecondaryButton(
                key: const ValueKey<String>('timeout-force-reversal-btn'),
                label: 'Force Reversal Inquiry',
                onPressed: canForceReversalInquiry ? onForceReversalInquiry : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReferenceRow extends StatelessWidget {
  const _ReferenceRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Text(
            label,
            style: AegisTypography.labelMd.copyWith(color: AegisColors.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AegisSpacing.xs),
        Text(value, style: AegisTypography.monoSm.copyWith(color: AegisColors.onSurface)),
      ],
    );
  }
}
