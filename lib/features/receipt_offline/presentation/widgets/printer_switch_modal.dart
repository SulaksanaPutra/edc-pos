import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_inset_container.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/features/receipt_offline/application/printer_device_info.dart';
import 'package:flutter/material.dart';

/// Canonical shared PrinterSwitchModal (`#72`) for 01A, 02A, and 04B.
class PrinterSwitchModal extends StatelessWidget {
  const PrinterSwitchModal({
    required this.printers,
    required this.onSelectAndReprint,
    this.isLoading = false,
    this.errorMessage,
    this.onRetry,
    this.onClose,
    super.key,
  });

  final List<PrinterDeviceInfo> printers;
  final ValueChanged<String> onSelectAndReprint;
  final bool isLoading;
  final String? errorMessage;
  final VoidCallback? onRetry;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return AegisModalSheet(
      maxWidth: 480,
      title: 'Switch Thermal Printer',
      onClose: onClose,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            if (isLoading)
              const Padding(
                key: ValueKey<String>('printer-switch-loading'),
                padding: EdgeInsets.symmetric(vertical: AegisSpacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CircularProgressIndicator(color: AegisColors.primary),
                    SizedBox(height: AegisSpacing.sm),
                    Text('Loading printers...', style: AegisTypography.bodyMd),
                  ],
                ),
              )
            else if (errorMessage case final message? when message.isNotEmpty) ...<Widget>[
              AegisCalloutBanner(
                key: const ValueKey<String>('printer-switch-error'),
                tone: AegisCalloutTone.warning,
                title: 'Unable to load printers',
                message: message,
                isLiveRegion: true,
              ),
              if (onRetry != null) ...<Widget>[
                const SizedBox(height: AegisSpacing.md),
                AegisPrimaryButton(
                  key: const ValueKey<String>('printer-switch-retry-btn'),
                  label: 'Retry',
                  onPressed: onRetry,
                ),
              ],
            ] else if (printers.isEmpty)
              AegisInsetContainer(
                key: const ValueKey<String>('printer-switch-empty'),
                hasBorder: true,
                child: Text(
                  'No printers configured',
                  style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final printer in printers) ...<Widget>[
                AegisInsetContainer(
                  key: ValueKey<String>('printer-row-${printer.id}'),
                  hasBorder: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              printer.name,
                              style: AegisTypography.titleMd.copyWith(color: AegisColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: printer.isConnected && printer.hasPaper
                                  ? AegisColors.successContainer
                                  : AegisColors.warningContainer,
                              borderRadius: AegisRadii.pillRadius,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AegisSpacing.sm,
                                vertical: AegisSpacing.xs,
                              ),
                              child: Text(
                                !printer.isConnected
                                    ? 'Offline'
                                    : (!printer.hasPaper ? 'Paper Out' : 'Ready'),
                                style: AegisTypography.labelSm.copyWith(
                                  color: printer.isConnected && printer.hasPaper
                                      ? AegisColors.onSuccessContainer
                                      : AegisColors.onWarningContainer,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AegisSpacing.sm),
                      AegisPrimaryButton(
                        key: ValueKey<String>('printer-select-${printer.id}'),
                        label: printer.isActive
                            ? 'Active · Reprint Duplicate'
                            : 'Switch & Reprint Duplicate',
                        onPressed: printer.isConnected && printer.hasPaper
                            ? () => onSelectAndReprint(printer.id)
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AegisSpacing.sm),
              ],
          ],
        ),
      ),
    );
  }
}
