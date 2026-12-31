import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/copy/strings/boot_shift_strings.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_animated_icon.dart';
import 'package:pos/core/ui/primitives/pos_settings_group.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal_footer.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_snapshot.dart';
import 'package:pos/ports/receipt_printer_port.dart';

class TerminalHealthModal extends StatelessWidget {
  const TerminalHealthModal({
    required this.integrity,
    required this.peripherals,
    super.key,
    this.onRunQuickCheck,
    this.onDone,
    this.extraSection,
  });

  static const double targetDialogWidth = 540;

  final TerminalIntegritySnapshot integrity;
  final PeripheralHealthSnapshot peripherals;
  final VoidCallback? onRunQuickCheck;
  final VoidCallback? onDone;
  final Widget? extraSection;

  static Future<void> show({
    required BuildContext context,
    required ValueListenable<TerminalIntegritySnapshot> integrityListenable,
    required ValueListenable<PeripheralHealthSnapshot> peripheralsListenable,
    VoidCallback? onRunQuickCheck,
    VoidCallback? onDone,
    Widget? extraSection,
  }) {
    Widget buildLiveSheet(BuildContext sheetContext) {
      return ValueListenableBuilder<TerminalIntegritySnapshot>(
        valueListenable: integrityListenable,
        builder: (_, integritySnapshot, __) {
          return ValueListenableBuilder<PeripheralHealthSnapshot>(
            valueListenable: peripheralsListenable,
            builder: (_, peripheralSnapshot, __) {
              return TerminalHealthModal(
                integrity: integritySnapshot,
                peripherals: peripheralSnapshot,
                onRunQuickCheck: onRunQuickCheck,
                onDone: onDone ?? () => Navigator.of(sheetContext).maybePop(),
                extraSection: extraSection,
              );
            },
          );
        },
      );
    }

    return PosModalSheet.present<void>(context: context, builder: buildLiveSheet);
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.strings.bootShift;
    final isBusy = integrity.isChecking || peripherals.isPinging;
    final handleDone = onDone ?? () => Navigator.of(context).maybePop();

    return PosModalSheet(
      title: strings.terminalHealth,
      maxWidth: targetDialogWidth,
      onClose: handleDone,
      footer: TerminalHealthModalFooter(
        isBusy: isBusy,
        onRunQuickCheck: onRunQuickCheck,
        onDone: handleDone,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          PosSettingsGroup(
            header: strings.coreChecks,
            useSubtleSurface: true,
            children: <Widget>[
              _IntegrityRow(
                strings: strings,
                label: strings.deviceIntegrity,
                status: integrity.isChecking
                    ? IntegrityCheckStatus.checking
                    : integrity.deviceIntegrity,
                verifiedText: strings.verified,
                warningText: strings.attentionRequired,
                failedText: strings.securityViolation,
              ),
              _IntegrityRow(
                strings: strings,
                label: strings.simBinding,
                status: integrity.isChecking
                    ? IntegrityCheckStatus.checking
                    : integrity.hardwareSimBinding,
                verifiedText: strings.matched,
                warningText: strings.reverify,
                failedText: strings.mismatch,
              ),
              _IntegrityRow(
                strings: strings,
                label: strings.clockSync,
                status: integrity.clockSyncStatus,
                verifiedText: integrity.clockSyncLabel(strings),
                warningText: integrity.clockSyncLabel(strings),
                failedText: integrity.clockSyncLabel(strings),
              ),
              _IntegrityRow(
                strings: strings,
                label: strings.transactionJournal,
                status: integrity.walStatus,
                verifiedText: integrity.walLabel(strings),
                warningText: integrity.walLabel(strings),
                failedText: integrity.walLabel(strings),
              ),
            ],
          ),
          const SizedBox(height: Spacing.lg),
          PosSettingsGroup(
            header: strings.peripherals,
            useSubtleSurface: true,
            children: <Widget>[
              _PeripheralRow(
                label: strings.edcTerminal,
                value: peripherals.edcDisplayLabel(strings),
                toneColor: _edcToneColor(peripherals),
              ),
              _PeripheralRow(
                label: strings.receiptPrinter,
                value: peripherals.printerDisplayLabel(strings, context.strings.receipt),
                toneColor: _printerToneColor(peripherals),
              ),
            ],
          ),
          if (extraSection case final Widget section) ...<Widget>[
            const SizedBox(height: Spacing.lg),
            section,
          ],
          const SizedBox(height: Spacing.md),
          Text(
            integrity.attestationTtlLabel(strings),
            textAlign: TextAlign.center,
            style: PosTypography.labelSm.copyWith(
              fontWeight: FontWeight.w400,
              color: PosColors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Color _edcToneColor(PeripheralHealthSnapshot snapshot) => snapshot.isPinging
      ? PosColors.onSurfaceVariant
      : switch (snapshot.edcStatus) {
          EdcHealthStatus.connected => PosColors.onSuccessContainer,
          EdcHealthStatus.reconnecting => PosColors.onWarningContainer,
          EdcHealthStatus.disconnected => PosColors.onErrorContainer,
          EdcHealthStatus.checking => PosColors.onSurfaceVariant,
        };

  Color _printerToneColor(PeripheralHealthSnapshot snapshot) => snapshot.isPinging
      ? PosColors.onSurfaceVariant
      : switch (snapshot.printerStatus) {
          PrinterStatus.paperOk => PosColors.onSuccessContainer,
          PrinterStatus.paperOut => PosColors.onErrorContainer,
          PrinterStatus.lidOpen => PosColors.onWarningContainer,
          PrinterStatus.lowBattery => PosColors.onWarningContainer,
          PrinterStatus.bluetoothTimeout => PosColors.onErrorContainer,
        };
}

class _IntegrityRow extends StatelessWidget {
  const _IntegrityRow({
    required this.strings,
    required this.label,
    required this.status,
    required this.verifiedText,
    required this.warningText,
    required this.failedText,
  });

  final BootShiftStrings strings;
  final String label;
  final IntegrityCheckStatus status;
  final String verifiedText;
  final String warningText;
  final String failedText;

  @override
  Widget build(BuildContext context) {
    final statusText = switch (status) {
      IntegrityCheckStatus.verified => verifiedText,
      IntegrityCheckStatus.warning => warningText,
      IntegrityCheckStatus.failed => failedText,
      IntegrityCheckStatus.checking => strings.checking,
    };
    final toneColor = switch (status) {
      IntegrityCheckStatus.verified => PosColors.onSuccessContainer,
      IntegrityCheckStatus.warning => PosColors.onWarningContainer,
      IntegrityCheckStatus.failed => PosColors.onErrorContainer,
      IntegrityCheckStatus.checking => PosColors.onSurfaceVariant,
    };
    final trailingWidget = switch (status) {
      IntegrityCheckStatus.verified => null,
      IntegrityCheckStatus.warning => const PosAnimatedIcon(
        LucideIcons.triangleAlert,
        size: PosIconSize.md,
        color: PosColors.onWarningContainer,
      ),
      IntegrityCheckStatus.failed => const PosAnimatedIcon(
        LucideIcons.circleAlert,
        size: PosIconSize.md,
        color: PosColors.onErrorContainer,
      ),
      IntegrityCheckStatus.checking => const PosAnimatedIcon(
        LucideIcons.loaderCircle,
        size: PosIconSize.sm,
        color: PosColors.primary,
        loop: true,
      ),
    };

    return KeyValueRow(
      label: label,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Flexible(
            child: Text(
              statusText,
              textAlign: TextAlign.end,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: PosTypography.labelMd.copyWith(color: toneColor),
            ),
          ),
          if (trailingWidget != null) ...<Widget>[
            const SizedBox(width: Spacing.xs),
            trailingWidget,
          ],
        ],
      ),
      labelMaxLines: 1,
      labelSoftWrap: false,
      semanticLabel: '$label: $statusText',
    );
  }
}

class _PeripheralRow extends StatelessWidget {
  const _PeripheralRow({required this.label, required this.value, required this.toneColor});

  final String label;
  final String value;
  final Color toneColor;

  @override
  Widget build(BuildContext context) {
    return KeyValueRow(
      label: label,
      labelMaxLines: 1,
      labelSoftWrap: false,
      semanticLabel: '$label: $value',
      trailing: Flexible(
        flex: 3,
        child: Text(
          value,
          textAlign: TextAlign.end,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: PosTypography.labelMd.copyWith(color: toneColor),
        ),
      ),
    );
  }
}
