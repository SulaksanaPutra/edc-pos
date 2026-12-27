import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_currency_text.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 04A Receipt Confirmed & Digital Receipt Dispatch (`#67`).
class ReceiptConfirmedScreen extends StatelessWidget {
  const ReceiptConfirmedScreen({
    required this.orderId,
    required this.amountMinor,
    required this.railLabel,
    required this.printCount,
    required this.onStartNewSale,
    this.isSelfCheckout = false,
    this.onPrintReceipt,
    this.onSendDigitalReceipt,
    super.key,
  });

  final String orderId;
  final int amountMinor;
  final String railLabel;
  final int printCount;
  final bool isSelfCheckout;
  final VoidCallback onStartNewSale;
  final VoidCallback? onPrintReceipt;
  final ValueChanged<String>? onSendDigitalReceipt;

  String get _printStatusText {
    if (printCount <= 0) {
      return 'Not printed yet.';
    }
    if (printCount == 1) {
      return 'Printed once.';
    }
    return 'Printed $printCount times.';
  }

  @override
  Widget build(BuildContext context) {
    const channels = <String>['WhatsApp', 'SMS', 'Email'];

    final heroCard = DecoratedBox(
      key: const ValueKey<String>('receipt-confirmed-hero'),
      decoration: BoxDecoration(
        color: AegisColors.surfaceContainer,
        borderRadius: AegisRadii.heroCardRadius,
        border: Border.all(color: AegisColors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AegisSpacing.xl),
        child: Column(
          children: <Widget>[
            const AegisIconBadge(
              icon: Icons.check_circle_rounded,
              tone: AegisIconBadgeTone.successSoft,
              size: AegisIconBadgeSize.xl,
              shape: AegisIconBadgeShape.circle,
            ),
            const SizedBox(height: AegisSpacing.sm),
            Text(
              isSelfCheckout ? 'Thank You! Payment Confirmed' : 'Payment Confirmed',
              style: AegisTypography.titleMd.copyWith(color: AegisColors.onSuccessContainer),
            ),
            const SizedBox(height: AegisSpacing.xs),
            AegisCurrencyText(
              amountMinor: amountMinor,
              style: AegisTypography.displayLg.copyWith(color: AegisColors.onSurface),
            ),
            const SizedBox(height: AegisSpacing.xs),
            Text(
              'Order #$orderId · $railLabel',
              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );

    final printerCard = AegisSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Receipt',
            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
          ),
          const SizedBox(height: AegisSpacing.xs),
          Text(
            _printStatusText,
            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
          ),
          const SizedBox(height: AegisSpacing.sm),
          AegisSecondaryButton(
            key: const ValueKey<String>('receipt-print-btn'),
            label: printCount >= 1 ? 'Reprint Receipt' : 'Print Receipt',
            onPressed: onPrintReceipt,
          ),
        ],
      ),
    );

    final digitalCard = AegisInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Digital Receipt',
            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
          ),
          const SizedBox(height: AegisSpacing.sm),
          Row(
            children: <Widget>[
              for (var i = 0; i < channels.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: AegisSpacing.sm),
                Expanded(
                  child: OutlinedButton(
                    key: ValueKey<String>('receipt-dispatch-${channels[i].toLowerCase()}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: AegisSpacing.sm),
                      shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                      foregroundColor: AegisColors.onSurface,
                    ),
                    onPressed: onSendDigitalReceipt == null
                        ? null
                        : () => onSendDigitalReceipt?.call(channels[i]),
                    child: Text(
                      channels[i],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    final startNewSaleButton = AegisPrimaryButton(
      key: const ValueKey<String>('receipt-start-new-sale-btn'),
      label: isSelfCheckout ? 'Done · Start Next Order' : 'Start New Sale',
      onPressed: onStartNewSale,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AegisSpacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              heroCard,
              const SizedBox(height: AegisSpacing.md),
              printerCard,
              const SizedBox(height: AegisSpacing.md),
              digitalCard,
              const SizedBox(height: AegisSpacing.md),
              startNewSaleButton,
            ],
          ),
        ),
      ),
    );
  }
}
