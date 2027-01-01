import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/ui/primitives/pos_icon_badge.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/ports/digital_receipt_port.dart';

class ReceiptConfirmedScreen extends StatelessWidget {
  const ReceiptConfirmedScreen({
    required this.orderId,
    required this.amountMinor,
    required this.printCount,
    required this.onStartNewSale,
    this.changeDueMinor = 0,
    this.isSelfCheckout = false,
    this.onPrintReceipt,
    this.onSendDigitalReceipt,
    this.details,
    super.key,
  });

  final String orderId;
  final int amountMinor;
  final int changeDueMinor;
  final int printCount;
  final bool isSelfCheckout;
  final VoidCallback onStartNewSale;
  final VoidCallback? onPrintReceipt;
  final ValueChanged<DigitalReceiptChannel>? onSendDigitalReceipt;
  final Widget? details;

  @override
  Widget build(BuildContext context) {
    const channels = DigitalReceiptChannel.values;

    final heroCard = DecoratedBox(
      key: const ValueKey<String>('receipt-confirmed-hero'),
      decoration: BoxDecoration(
        color: PosColors.successContainer,
        borderRadius: Radii.heroCardRadius,
        border: Border.all(color: PosColors.success),
      ),
      child: Padding(
        padding: EdgeInsets.all(Spacing.xl),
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
            SizedBox(height: Spacing.sm),
            Text(
              context.strings.receipt.paymentConfirmed,
              textAlign: TextAlign.center,
              style: PosTypography.titleMd.copyWith(color: PosColors.onSuccessContainer),
            ),
            SizedBox(height: Spacing.xs),
            PosCurrencyText(
              amountMinor: amountMinor,
              style: PosTypography.displayLg.copyWith(color: PosColors.onSuccessContainer),
            ),
            if (changeDueMinor > 0) ...<Widget>[
              SizedBox(height: Spacing.sm),
              Text(
                context.strings.payment.changeDue,
                style: PosTypography.labelMd.copyWith(color: PosColors.onSuccessContainer),
              ),
              PosCurrencyText(
                key: const ValueKey<String>('receipt-change-due'),
                amountMinor: changeDueMinor,
                style: PosTypography.titleMd.copyWith(color: PosColors.onSuccessContainer),
              ),
            ],
            SizedBox(height: Spacing.sm),
            Text(
              context.strings.common.orderNumber(orderId),
              textAlign: TextAlign.center,
              style: PosTypography.monoSm.copyWith(color: PosColors.onSuccessContainer),
            ),
          ],
        ),
      ),
    );

    final printButton = PosSecondaryButton(
      key: const ValueKey<String>('receipt-print-btn'),
      label: printCount >= 1
          ? context.strings.receipt.reprintReceipt
          : context.strings.receipt.printReceipt,
      onPressed: onPrintReceipt,
    );

    final digitalCard = PosInsetContainer(
      hasBorder: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            context.strings.receipt.digitalReceipt,
            style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
          ),
          SizedBox(height: Spacing.sm),
          Row(
            children: <Widget>[
              for (var i = 0; i < channels.length; i++) ...<Widget>[
                if (i > 0) SizedBox(width: Spacing.sm),
                Expanded(
                  child: PosSecondaryButton(
                    key: ValueKey<String>('receipt-dispatch-${channels[i].name}'),
                    label: channels[i].label,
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
      label: isSelfCheckout
          ? context.strings.receipt.startNewOrder
          : context.strings.receipt.startNewSale,
      onPressed: onStartNewSale,
    );

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(Spacing.pageMargin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              heroCard,
              if (details case final details?) ...<Widget>[SizedBox(height: Spacing.md), details],
              SizedBox(height: Spacing.md),
              digitalCard,
              SizedBox(height: Spacing.md),
              startNewSaleButton,
              SizedBox(height: Spacing.sm),
              printButton,
            ],
          ),
        ),
      ),
    );
  }
}
