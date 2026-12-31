import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_callout_banner.dart';
import 'package:pos/core/ui/primitives/pos_inset_container.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/core/ui/primitives/pos_smooth_step_switcher.dart';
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
    final resolvedError = errorMessage;
    return PosModalSheet(
      maxWidth: 480,
      title: context.strings.receipt.switchThermalPrinter,
      onClose: onClose,
      child: PosSmoothStepSwitcher(
        child: isLoading
            ? Padding(
                key: const ValueKey<String>('printer-switch-loading'),
                padding: const EdgeInsets.symmetric(vertical: Spacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    const PosAnimatedIcon(
                      LucideIcons.loaderCircle,
                      size: PosIconSize.xxl,
                      color: PosColors.primary,
                      loop: true,
                    ),
                    const SizedBox(height: Spacing.sm),
                    Text(context.strings.receipt.loadingPrinters, style: PosTypography.bodyMd),
                  ],
                ),
              )
            : (resolvedError != null && resolvedError.isNotEmpty)
            ? Column(
                key: const ValueKey<String>('printer-switch-error-step'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  PosCalloutBanner(
                    key: const ValueKey<String>('printer-switch-error'),
                    tone: CalloutTone.warning,
                    title: context.strings.receipt.printersFailed,
                    message: resolvedError,
                    isLiveRegion: true,
                  ),
                  if (onRetry != null) ...<Widget>[
                    const SizedBox(height: Spacing.md),
                    PosPrimaryButton(
                      key: const ValueKey<String>('printer-switch-retry-btn'),
                      label: context.strings.common.retry,
                      onPressed: onRetry,
                    ),
                  ],
                ],
              )
            : printers.isEmpty
            ? PosInsetContainer(
                key: const ValueKey<String>('printer-switch-empty'),
                hasBorder: true,
                child: Text(
                  context.strings.receipt.noPrinters,
                  style: PosTypography.bodyMd.copyWith(color: PosColors.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              )
            : Column(
                key: const ValueKey<String>('printer-switch-list'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  for (final printer in printers) ...<Widget>[
                    PosInsetContainer(
                      key: ValueKey<String>('printer-row-${printer.id}'),
                      hasBorder: true,
                      padding: const EdgeInsets.symmetric(
                        horizontal: Spacing.md,
                        vertical: Spacing.sm,
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              printer.name,
                              style: PosTypography.titleMd.copyWith(color: PosColors.onSurface),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: Spacing.sm),
                          PosSmoothStepSwitcher(
                            animateSize: false,
                            slide: false,
                            crossfade: true,
                            child: printer.isConnected && printer.hasPaper
                                ? PosPrimaryButton(
                                    key: ValueKey<String>('printer-select-${printer.id}'),
                                    isExpanded: false,
                                    minHeight: 48,
                                    label: printer.isActive
                                        ? context.strings.receipt.reprint
                                        : context.strings.receipt.switchAndReprint,
                                    onPressed: () => onSelectAndReprint(printer.id),
                                  )
                                : PosSecondaryButton(
                                    key: ValueKey<String>('printer-select-${printer.id}'),
                                    label: !printer.isConnected
                                        ? context.strings.common.offline
                                        : context.strings.receipt.paperOut,
                                    isEnabled: false,
                                    onPressed: null,
                                  ),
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
