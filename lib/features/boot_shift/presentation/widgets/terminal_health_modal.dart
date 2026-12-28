import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/modal_sheet.dart';
import 'package:pos/core/ui/primitives/primary_button.dart';
import 'package:pos/core/ui/primitives/secondary_button.dart';
import 'package:pos/core/ui/primitives/settings_group.dart';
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
    final isTablet = MediaQuery.sizeOf(context).width >= Spacing.tabletBreakpoint;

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

    if (isTablet) {
      return showDialog<void>(
        context: context,
        barrierColor: PosColors.scrim,
        builder: buildLiveSheet,
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: PosColors.scrim,
      elevation: 0,
      builder: buildLiveSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = integrity.isChecking || peripherals.isPinging;
    final handleDone = onDone ?? () => Navigator.of(context).maybePop();

    return ModalSheet(
      title: 'Terminal Health',
      showCloseButton: false,
      maxWidth: targetDialogWidth,
      onClose: handleDone,
      footer: _ModalFooter(isBusy: isBusy, onRunQuickCheck: onRunQuickCheck, onDone: handleDone),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SettingsGroup(
            header: 'Core Integrity Checks',
            useSubtleSurface: true,
            children: <Widget>[
              _buildIntegrityRow(
                label: 'Device Integrity',
                icon: Icons.verified_user_outlined,
                status: integrity.isChecking
                    ? IntegrityCheckStatus.checking
                    : integrity.deviceIntegrity,
                verifiedText: 'Verified',
                warningText: 'Attention Required',
                failedText: 'Security Violation',
              ),
              _buildIntegrityRow(
                label: 'Hardware & SIM Binding',
                icon: Icons.memory_outlined,
                status: integrity.isChecking
                    ? IntegrityCheckStatus.checking
                    : integrity.hardwareSimBinding,
                verifiedText: 'Matched',
                warningText: 'Re-verify Binding',
                failedText: 'Mismatch',
              ),
              _buildIntegrityRow(
                label: 'Server Clock Sync',
                icon: Icons.schedule_outlined,
                status: integrity.clockSyncStatus,
                verifiedText: integrity.clockSyncLabel,
                warningText: integrity.clockSyncLabel,
                failedText: integrity.clockSyncLabel,
              ),
              _buildIntegrityRow(
                label: 'Transaction Journal (WAL)',
                icon: Icons.storage_outlined,
                status: integrity.walStatus,
                verifiedText: integrity.walLabel,
                warningText: integrity.walLabel,
                failedText: integrity.walLabel,
              ),
            ],
          ),
          const SizedBox(height: Spacing.lg),
          SettingsGroup(
            header: 'Hardware Peripherals',
            useSubtleSurface: true,
            children: <Widget>[
              _buildPeripheralRow(
                label: 'EDC Terminal',
                icon: Icons.point_of_sale_outlined,
                value: peripherals.edcDisplayLabel,
                toneColor: _edcToneColor(peripherals),
              ),
              _buildPeripheralRow(
                label: 'Receipt Printer',
                icon: Icons.print_outlined,
                value: peripherals.printerDisplayLabel,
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
            integrity.attestationTtlLabel,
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

  Widget _buildIntegrityRow({
    required String label,
    required IconData icon,
    required IntegrityCheckStatus status,
    required String verifiedText,
    required String warningText,
    required String failedText,
  }) {
    final statusText = switch (status) {
      IntegrityCheckStatus.verified => verifiedText,
      IntegrityCheckStatus.warning => warningText,
      IntegrityCheckStatus.failed => failedText,
      IntegrityCheckStatus.checking => 'Checking...',
    };
    final toneColor = switch (status) {
      IntegrityCheckStatus.verified => PosColors.onSuccessContainer,
      IntegrityCheckStatus.warning => PosColors.onWarningContainer,
      IntegrityCheckStatus.failed => PosColors.onErrorContainer,
      IntegrityCheckStatus.checking => PosColors.onSurfaceVariant,
    };
    final trailingWidget = switch (status) {
      IntegrityCheckStatus.verified => null,
      IntegrityCheckStatus.warning => const Icon(
        Icons.warning_amber_rounded,
        size: 18,
        color: PosColors.onWarningContainer,
      ),
      IntegrityCheckStatus.failed => const Icon(
        Icons.error_outline,
        size: 18,
        color: PosColors.onErrorContainer,
      ),
      IntegrityCheckStatus.checking => const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(PosColors.primary),
        ),
      ),
    };

    return KeyValueRow(
      label: label,
      leadingIcon: icon,
      leadingIconColor: PosColors.onSurfaceVariant,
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

  Widget _buildPeripheralRow({
    required String label,
    required IconData icon,
    required String value,
    required Color toneColor,
  }) {
    return KeyValueRow(
      label: label,
      leadingIcon: icon,
      leadingIconColor: PosColors.onSurfaceVariant,
      labelMaxLines: 1,
      labelSoftWrap: false,
      semanticLabel: '$label: $value',
      trailing: Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: PosTypography.labelMd.copyWith(color: toneColor),
        ),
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

class _ModalFooter extends StatelessWidget {
  const _ModalFooter({required this.isBusy, required this.onRunQuickCheck, required this.onDone});

  final bool isBusy;
  final VoidCallback? onRunQuickCheck;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final quickCheckButton = SecondaryButton(
      label: 'Run Quick Check',
      leadingIcon: Icons.refresh,
      isLoading: isBusy,
      isExpanded: true,
      onPressed: onRunQuickCheck,
    );
    final doneButton = PrimaryButton(label: 'Done', onPressed: onDone);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              quickCheckButton,
              const SizedBox(height: Spacing.sm),
              doneButton,
            ],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: quickCheckButton),
            const SizedBox(width: Spacing.md),
            Expanded(child: doneButton),
          ],
        );
      },
    );
  }
}
