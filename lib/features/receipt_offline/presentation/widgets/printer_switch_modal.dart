import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/features/receipt_offline/application/printer_device_info.dart';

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
    return ModalSheet(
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
                padding: EdgeInsets.symmetric(vertical: Spacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    CircularProgressIndicator(color: PosColors.primary),
                    SizedBox(height: Spacing.sm),
                    Text('Loading printers...', style: PosTypography.bodyMd),
                  ],
                ),
              )
            else if (errorMessage case final message? when message.isNotEmpty) ...<Widget>[
              CalloutBanner(
                key: const ValueKey<String>('printer-switch-error'),
                tone: CalloutTone.warning,
                title: 'Unable to load printers',
                message: message,
                isLiveRegion: true,
              ),
              if (onRetry != null) ...<Widget>[
                const SizedBox(height: Spacing.md),
                PrimaryButton(
                  key: const ValueKey<String>('printer-switch-retry-btn'),
                  label: 'Retry',
                  onPressed: onRetry,
                ),
              ],
            ] else if (printers.isEmpty)
              InsetContainer(
                key: const ValueKey<String>('printer-switch-empty'),
                hasBorder: true,
                child: Text(
                  'No printers configured',
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final printer in printers) ...<Widget>[
                InsetContainer(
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
                              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: printer.isConnected && printer.hasPaper
                                  ? PosColors.successContainer
                                  : PosColors.warningContainer,
                              borderRadius: Radii.pillRadius,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: Spacing.sm,
                                vertical: Spacing.xs,
                              ),
                              child: Text(
                                !printer.isConnected
                                    ? 'Offline'
                                    : (!printer.hasPaper ? 'Paper Out' : 'Ready'),
                                style: PosTypography.labelSm.copyWith(
                                  color: printer.isConnected && printer.hasPaper
                                      ? PosColors.onSuccessContainer
                                      : PosColors.onWarningContainer,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Spacing.sm),
                      PrimaryButton(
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
                const SizedBox(height: Spacing.sm),
              ],
          ],
        ),
      ),
    );
  }
}
