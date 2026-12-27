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

  @override
  Widget build(BuildContext context) {
    final heroCard = DecoratedBox(
      key: const ValueKey<String>('receipt-confirmed-hero'),
      decoration: const BoxDecoration(
        color: AegisColors.successContainer,
        borderRadius: AegisRadii.heroCardRadius,
      ),
      child: Padding(
        padding: const EdgeInsets.all(AegisSpacing.xl),
        child: Column(
          children: <Widget>[
            const AegisIconBadge(
              icon: Icons.check_circle_rounded,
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
              style: AegisTypography.displayLg.copyWith(color: AegisColors.onSuccessContainer),
            ),
            const SizedBox(height: AegisSpacing.xs),
            Text(
              'Order #$orderId · $railLabel',
              style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSuccessContainer),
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
            'Thermal Printer',
            style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
          ),
          const SizedBox(height: AegisSpacing.xs),
          Text(
            printCount >= 1
                ? 'Printed $printCount time(s). Next copy includes DUPLICATE header.'
                : 'Ready to print original receipt.',
            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
          ),
          const SizedBox(height: AegisSpacing.sm),
          AegisSecondaryButton(
            key: const ValueKey<String>('receipt-print-btn'),
            label: printCount >= 1 ? 'Reprint Duplicate Receipt' : 'Print Receipt',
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
          Wrap(
            spacing: AegisSpacing.xs,
            runSpacing: AegisSpacing.xs,
            children: <Widget>[
              for (final channel in const <String>['WhatsApp', 'SMS', 'Email'])
                OutlinedButton(
                  key: ValueKey<String>('receipt-dispatch-${channel.toLowerCase()}'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(96, 48),
                    shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                    foregroundColor: AegisColors.onSurface,
                  ),
                  onPressed: onSendDigitalReceipt == null
                      ? null
                      : () => onSendDigitalReceipt?.call(channel),
                  child: Text(channel),
                ),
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTablet = constraints.maxWidth >= AegisSpacing.tabletBreakpoint;
        if (isTablet) {
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AegisSpacing.xl),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          heroCard,
                          const SizedBox(height: AegisSpacing.md),
                          startNewSaleButton,
                        ],
                      ),
                    ),
                    const SizedBox(width: AegisSpacing.lg),
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          printerCard,
                          const SizedBox(height: AegisSpacing.md),
                          digitalCard,
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AegisSpacing.md),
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
      },
    );
  }
}
