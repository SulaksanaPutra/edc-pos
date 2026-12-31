import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/copy/strings/receipt_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/features/receipt_offline/application/printer_fault_code.dart';

class PrinterFaultRecoveryCard extends StatelessWidget {
  const PrinterFaultRecoveryCard({
    required this.faultCode,
    required this.onRetryPrint,
    required this.onSwitchPrinter,
    required this.onQueueForLater,
    required this.onStartNewSale,
    super.key,
  });

  final PrinterFaultCode faultCode;
  final VoidCallback onRetryPrint;
  final VoidCallback onSwitchPrinter;
  final VoidCallback onQueueForLater;
  final VoidCallback onStartNewSale;

  String _faultTitle(ReceiptStrings strings) {
    return switch (faultCode) {
      PrinterFaultCode.paperOut => strings.printerOutOfPaper,
      PrinterFaultCode.lidOpen => strings.printerLidOpen,
      PrinterFaultCode.lowBattery => strings.printerLowBattery,
      PrinterFaultCode.bluetoothTimeout => strings.printerTimedOut,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.receipt;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(Spacing.md),
          child: PosSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                PosCalloutBanner(
                  key: const ValueKey<String>('printer-fault-banner'),
                  tone: CalloutTone.warning,
                  title: _faultTitle(strings),
                  message: strings.paymentSaved,
                  isLiveRegion: true,
                ),
                const SizedBox(height: Spacing.md),
                PosSecondaryButton(
                  key: const ValueKey<String>('printer-retry-btn'),
                  label: strings.retryPrint,
                  onPressed: onRetryPrint,
                ),
                const SizedBox(height: Spacing.sm),
                PosSecondaryButton(
                  key: const ValueKey<String>('printer-switch-btn'),
                  label: strings.switchPrinter,
                  onPressed: onSwitchPrinter,
                ),
                const SizedBox(height: Spacing.sm),
                PosSecondaryButton(
                  key: const ValueKey<String>('printer-queue-later-btn'),
                  label: strings.queueForLater,
                  onPressed: onQueueForLater,
                ),
                const SizedBox(height: Spacing.md),
                PosPrimaryButton(
                  key: const ValueKey<String>('printer-fault-start-new-sale-btn'),
                  label: strings.startNewSale,
                  onPressed: onStartNewSale,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
