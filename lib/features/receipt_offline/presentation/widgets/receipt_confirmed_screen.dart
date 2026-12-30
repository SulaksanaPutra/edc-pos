import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';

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
    const channels = <String>['WhatsApp', 'SMS', 'Email'];

    final heroCard = DecoratedBox(
      key: const ValueKey<String>('receipt-confirmed-hero'),
      decoration: BoxDecoration(
        color: PosColors.successContainer,
        borderRadius: Radii.heroCardRadius,
        border: Border.all(color: PosColors.success),
      ),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.xl),
        child: Column(
          children: <Widget>[
            const PosIconBadge(
              icon: LucideIcons.circleCheck,
              tone: IconBadgeTone.successSoft,
              size: IconBadgeSize.xl,
              shape: IconBadgeShape.circle,
              animate: true,
              pulseRing: true,
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              'Payment Confirmed',
              textAlign: TextAlign.center,
              style: PosTypography.titleMd.copyWith(color: PosColors.onSuccessContainer),
            ),
            const SizedBox(height: Spacing.xs),
            PosCurrencyText(
              amountMinor: amountMinor,
              style: PosTypography.displayLg.copyWith(color: PosColors.onSuccessContainer),
            ),
            const SizedBox(height: Spacing.sm),
            Text(
              'Order #$orderId',
              textAlign: TextAlign.center,
              style: PosTypography.monoSm.copyWith(color: PosColors.onSuccessContainer),
            ),
          ],
        ),
      ),
    );

    final printButton = PosSecondaryButton(
      key: const ValueKey<String>('receipt-print-btn'),
      label: printCount >= 1 ? 'Reprint Receipt' : 'Print Receipt',
      onPressed: onPrintReceipt,
    );

    final digitalCard = PosInsetContainer(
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
                  child: PosSecondaryButton(
                    key: ValueKey<String>('receipt-dispatch-${channels[i].toLowerCase()}'),
                    label: channels[i],
                    onPressed: onSendDigitalReceipt == null
                        ? null
                        : () => onSendDigitalReceipt?.call(channels[i]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    final startNewSaleButton = PosPrimaryButton(
      key: const ValueKey<String>('receipt-start-new-sale-btn'),
      label: isSelfCheckout ? 'Start New Order' : 'Start New Sale',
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
              digitalCard,
              const SizedBox(height: Spacing.md),
              startNewSaleButton,
              const SizedBox(height: Spacing.sm),
              printButton,
            ],
          ),
        ),
      ),
    );
  }
}
