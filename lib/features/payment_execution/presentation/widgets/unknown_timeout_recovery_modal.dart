import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';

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
        ? context.strings.payment.stillNoResponse(attemptNumber)
        : context.strings.payment.checkingAttempt(attemptNumber, safeMax, retryingInSeconds);

    return PopScope(
      canPop: false,
      child: PosModalSheet(
        maxWidth: 480,
        isBlocking: true,
        title: context.strings.payment.statusUnknown,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Semantics(
              key: const ValueKey<String>('timeout-do-not-recharge-callout'),
              liveRegion: true,
              child: PosInsetContainer(
                hasBorder: true,
                tone: InsetContainerTone.warning,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const PosIconBadge(
                      icon: LucideIcons.hourglass,
                      tone: IconBadgeTone.warningSoft,
                      size: IconBadgeSize.xl,
                      shape: IconBadgeShape.circle,
                      animate: true,
                      loop: true,
                    ),
                    const SizedBox(height: Spacing.sm),
                    Text(
                      context.strings.payment.doNotChargeAgain,
                      style: PosTypography.titleMd.copyWith(color: PosColors.onWarningContainer),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: Spacing.xs),
                    Text(
                      context.strings.payment.checkingWentThrough,
                      style: PosTypography.bodyMd.copyWith(color: PosColors.onWarningContainer),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: Spacing.md),
            LinearProgressIndicator(
              key: const ValueKey<String>('timeout-inquiry-progress'),
              value: progress,
              color: PosColors.warning,
              backgroundColor: PosColors.outlineVariant,
            ),
            const SizedBox(height: Spacing.xs),
            Text(
              statusLine,
              key: const ValueKey<String>('timeout-status-line'),
              style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
            ),
            const SizedBox(height: Spacing.md),
            PosInsetContainer(
              hasBorder: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _ReferenceRow(label: context.strings.payment.orderRef, value: orderReference),
                  const SizedBox(height: Spacing.xs),
                  _ReferenceRow(label: context.strings.payment.method, value: paymentMethodLabel),
                  const SizedBox(height: Spacing.xs),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          context.strings.common.amount,
                          style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: Spacing.xs),
                      PosCurrencyText(
                        amountMinor: amountMinor,
                        style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: Spacing.md),
            PosSecondaryButton(
              key: const ValueKey<String>('timeout-force-reversal-btn'),
              label: context.strings.payment.cancelCheckReversal,
              onPressed: canForceReversalInquiry ? onForceReversalInquiry : null,
            ),
          ],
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
            style: PosTypography.labelMd.copyWith(color: PosColors.onSurface),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: Spacing.xs),
        Text(value, style: PosTypography.monoSm.copyWith(color: PosColors.onSurface)),
      ],
    );
  }
}
