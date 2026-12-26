import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/printer_fault_code.dart';
import 'package:flutter/material.dart';

/// Canonical Screen 04B Post-Approval Printer Fault Decoupled Recovery (`#69`).
/// Keeps `Start New Sale` 100% enabled regardless of thermal printer faults (`UI-04`).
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
      PrinterFaultCode.paperOut => 'Printer Paper Out (FM-06)',
      PrinterFaultCode.lidOpen => 'Printer Lid Open (FM-07)',
      PrinterFaultCode.lowBattery => 'Printer Low Battery',
      PrinterFaultCode.bluetoothTimeout => 'Bluetooth Printer Timeout (FM-08)',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AegisSpacing.md),
          child: AegisSurfaceCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                AegisCalloutBanner(
                  key: const ValueKey<String>('printer-fault-banner'),
                  tone: AegisCalloutTone.warning,
                  title: _faultTitle,
                  message:
                      'Payment is already approved and recorded in WAL. Retry prints with DUPLICATE header or continue selling.',
                  isLiveRegion: true,
                ),
                const SizedBox(height: AegisSpacing.md),
                AegisSecondaryButton(
                  key: const ValueKey<String>('printer-retry-btn'),
                  label: 'Retry Print (Duplicate Copy)',
                  onPressed: onRetryPrint,
                ),
                const SizedBox(height: AegisSpacing.sm),
                AegisSecondaryButton(
                  key: const ValueKey<String>('printer-switch-btn'),
                  label: 'Switch Printer',
                  onPressed: onSwitchPrinter,
                ),
                const SizedBox(height: AegisSpacing.sm),
                AegisSecondaryButton(
                  key: const ValueKey<String>('printer-queue-later-btn'),
                  label: 'Queue for Later',
                  onPressed: onQueueForLater,
                ),
                const SizedBox(height: AegisSpacing.md),
                AegisPrimaryButton(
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
