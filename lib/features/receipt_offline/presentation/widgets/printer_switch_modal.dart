import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/callout_banner.dart';
import 'package:pos/core/ui/primitives/inset_container.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/smooth_step_switcher.dart';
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
    return ModalSheet(
      maxWidth: 480,
      title: 'Switch Thermal Printer',
      onClose: onClose,
      child: SmoothStepSwitcher(
        child: isLoading
            ? const Padding(
                key: ValueKey<String>('printer-switch-loading'),
                padding: EdgeInsets.symmetric(vertical: Spacing.lg),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    PosAnimatedIcon(
                      LucideIcons.loaderCircle,
                      size: PosIconSize.xxl,
                      color: PosColors.primary,
                      loop: true,
                    ),
                    SizedBox(height: Spacing.sm),
                    Text('Loading printers...', style: PosTypography.bodyMd),
                  ],
                ),
              )
            : (resolvedError != null && resolvedError.isNotEmpty)
            ? Column(
                key: const ValueKey<String>('printer-switch-error-step'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  CalloutBanner(
                    key: const ValueKey<String>('printer-switch-error'),
                    tone: CalloutTone.warning,
                    title: 'Unable to load printers',
                    message: resolvedError,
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
                ],
              )
            : printers.isEmpty
            ? InsetContainer(
                key: const ValueKey<String>('printer-switch-empty'),
                hasBorder: true,
                child: Text(
                  'No printers configured',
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
                    InsetContainer(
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
                          SmoothStepSwitcher(
                            animateSize: false,
                            slide: false,
                            crossfade: true,
                            child: printer.isConnected && printer.hasPaper
                                ? PrimaryButton(
                                    key: ValueKey<String>('printer-select-${printer.id}'),
                                    isExpanded: false,
                                    minHeight: 48,
                                    label: printer.isActive ? 'Reprint' : 'Switch & Reprint',
                                    onPressed: () => onSelectAndReprint(printer.id),
                                  )
                                : SecondaryButton(
                                    key: ValueKey<String>('printer-select-${printer.id}'),
                                    label: !printer.isConnected ? 'Offline' : 'Paper Out',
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
