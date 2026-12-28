import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/currency_text.dart';
import 'package:pos/core/ui/primitives/icon_badge.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/surface_card.dart';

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
        color: PosColors.surfaceContainer,
        borderRadius: Radii.heroCardRadius,
        border: Border.all(color: PosColors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          children: <Widget>[
            const IconBadge(
              icon: LucideIcons.circleCheck,
              tone: IconBadgeTone.successSoft,
              size: IconBadgeSize.xl,
              shape: IconBadgeShape.circle,
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              isSelfCheckout ? 'Thank You! Payment Confirmed' : 'Payment Confirmed',
              style: PosTypography.titleMd.copyWith(color: PosColors.onSuccessContainer),
            ),
            const SizedBox(height: Spacing.xs),
            CurrencyText(
              amountMinor: amountMinor,
              style: PosTypography.displayLg.copyWith(color: PosColors.onSurface),
            ),
            const SizedBox(height: Spacing.xs),
            Text(
              'Order #$orderId · $railLabel',
              style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );

    final printerCard = SurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text('Receipt', style: PosTypography.titleMd.copyWith(color: PosColors.onSurface)),
          const SizedBox(height: Spacing.xs),
          Text(
            _printStatusText,
            style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
          ),
          const SizedBox(height: Spacing.sm),
          SecondaryButton(
            key: const ValueKey<String>('receipt-print-btn'),
            label: printCount >= 1 ? 'Reprint Receipt' : 'Print Receipt',
            onPressed: onPrintReceipt,
          ),
        ],
      ),
    );

    final digitalCard = InsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            'Digital Receipt',
            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
          ),
          const SizedBox(height: Spacing.sm),
          Row(
            children: <Widget>[
              for (var i = 0; i < channels.length; i++) ...<Widget>[
                if (i > 0) const SizedBox(width: Spacing.sm),
                Expanded(
                  child: OutlinedButton(
                    key: ValueKey<String>('receipt-dispatch-${channels[i].toLowerCase()}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      padding: const EdgeInsets.symmetric(horizontal: Spacing.sm),
                      shape: const RoundedRectangleBorder(borderRadius: Radii.controlRadius),
                      foregroundColor: PosColors.onSurface,
                    ),
                    onPressed: onSendDigitalReceipt == null
                        ? null
                        : () => onSendDigitalReceipt?.call(channels[i]),
                    child: Text(channels[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    final startNewSaleButton = PrimaryButton(
      key: const ValueKey<String>('receipt-start-new-sale-btn'),
      label: isSelfCheckout ? 'Done · Start Next Order' : 'Start New Sale',
      onPressed: onStartNewSale,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Spacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              heroCard,
              const SizedBox(height: Spacing.md),
              printerCard,
              const SizedBox(height: Spacing.md),
              digitalCard,
              const SizedBox(height: Spacing.md),
              startNewSaleButton,
            ],
          ),
        ),
      ),
    );
  }
}
