import 'package:flutter/material.dart';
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

  String get _faultTitle {
    return switch (faultCode) {
      PrinterFaultCode.paperOut => 'Printer Out of Paper',
      PrinterFaultCode.lidOpen => 'Printer Lid Open',
      PrinterFaultCode.lowBattery => 'Printer Low Battery',
      PrinterFaultCode.bluetoothTimeout => 'Printer Connection Timed Out',
    };
  }

  @override
  Widget build(BuildContext context) {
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
                  title: _faultTitle,
                  message: 'Payment is saved. Reprint a duplicate copy or start the next sale.',
                  isLiveRegion: true,
                ),
                const SizedBox(height: Spacing.md),
                PosSecondaryButton(
                  key: const ValueKey<String>('printer-retry-btn'),
                  label: 'Retry Print (Duplicate Copy)',
                  onPressed: onRetryPrint,
                ),
                const SizedBox(height: Spacing.sm),
                PosSecondaryButton(
                  key: const ValueKey<String>('printer-switch-btn'),
                  label: 'Switch Printer',
                  onPressed: onSwitchPrinter,
                ),
                const SizedBox(height: Spacing.sm),
                PosSecondaryButton(
                  key: const ValueKey<String>('printer-queue-later-btn'),
                  label: 'Queue for Later',
                  onPressed: onQueueForLater,
                ),
                const SizedBox(height: Spacing.md),
                PosPrimaryButton(
                  key: const ValueKey<String>('printer-fault-start-new-sale-btn'),
                  label: 'Start New Sale',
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
