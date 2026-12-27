import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_settings_group.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/terminal_health_snapshot.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Canonical shared `01B` Terminal Health & Pre-Flight Diagnostics modal.
class TerminalHealthModal extends StatelessWidget {
  const TerminalHealthModal({
    required this.integrity,
    required this.peripherals,
    super.key,
    this.onRunQuickCheck,
    this.onDone,
    this.extraSection,
  });

  /// Requested tablet dialog width per `docs/ui-contract.md` Section 4.1.
  static const double targetDialogWidth = 540;

  final TerminalIntegritySnapshot integrity;
  final PeripheralHealthSnapshot peripherals;
  final VoidCallback? onRunQuickCheck;
  final VoidCallback? onDone;
  final Widget? extraSection;

  /// Presents `01B` bound to live [ValueListenable] streams so tapping
  /// `Run Quick Check` updates rows in place without dismissing the sheet.
  static Future<void> show({
    required BuildContext context,
    required ValueListenable<TerminalIntegritySnapshot> integrityListenable,
    required ValueListenable<PeripheralHealthSnapshot> peripheralsListenable,
    VoidCallback? onRunQuickCheck,
    VoidCallback? onDone,
    Widget? extraSection,
  }) {
    final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;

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
        barrierColor: AegisColors.scrim,
        builder: buildLiveSheet,
      );
    }

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AegisColors.scrim,
      elevation: 0,
      builder: buildLiveSheet,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = integrity.isChecking || peripherals.isPinging;
    final handleDone = onDone ?? () => Navigator.of(context).maybePop();

    return AegisModalSheet(
      title: 'Terminal Health',
      showCloseButton: false,
      maxWidth: targetDialogWidth,
      onClose: handleDone,
      footer: _ModalFooter(isBusy: isBusy, onRunQuickCheck: onRunQuickCheck, onDone: handleDone),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          AegisSettingsGroup(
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
          const SizedBox(height: AegisSpacing.lg),
          AegisSettingsGroup(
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
            const SizedBox(height: AegisSpacing.lg),
            section,
          ],
          const SizedBox(height: AegisSpacing.md),
          Text(
            integrity.attestationTtlLabel,
            textAlign: TextAlign.center,
            style: AegisTypography.labelSm.copyWith(
              fontWeight: FontWeight.w400,
              color: AegisColors.onSurfaceVariant,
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
      IntegrityCheckStatus.verified => AegisColors.onSuccessContainer,
      IntegrityCheckStatus.warning => AegisColors.onWarningContainer,
      IntegrityCheckStatus.failed => AegisColors.onErrorContainer,
      IntegrityCheckStatus.checking => AegisColors.onSurfaceVariant,
    };
    final trailingIcon = switch (status) {
      IntegrityCheckStatus.verified => const Icon(
        Icons.check,
        size: 18,
        color: AegisColors.onSuccessContainer,
      ),
      IntegrityCheckStatus.warning => const Icon(
        Icons.warning_amber_rounded,
        size: 18,
        color: AegisColors.onWarningContainer,
      ),
      IntegrityCheckStatus.failed => const Icon(
        Icons.error_outline,
        size: 18,
        color: AegisColors.onErrorContainer,
      ),
      IntegrityCheckStatus.checking => const SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          valueColor: AlwaysStoppedAnimation<Color>(AegisColors.primary),
        ),
      ),
    };

    return AegisKeyValueRow(
      label: label,
      value: statusText,
      leadingIcon: icon,
      leadingIconColor: toneColor,
      trailing: trailingIcon,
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
    return AegisKeyValueRow(
      label: label,
      leadingIcon: icon,
      labelMaxLines: 1,
      labelSoftWrap: false,
      semanticLabel: '$label: $value',
      trailing: Flexible(
        child: Text(
          value,
          textAlign: TextAlign.end,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AegisTypography.labelSm.copyWith(color: toneColor),
        ),
      ),
    );
  }

  Color _edcToneColor(PeripheralHealthSnapshot snapshot) => snapshot.isPinging
      ? AegisColors.onSurfaceVariant
      : switch (snapshot.edcStatus) {
          EdcHealthStatus.connected => AegisColors.onSuccessContainer,
          EdcHealthStatus.reconnecting => AegisColors.onWarningContainer,
          EdcHealthStatus.disconnected => AegisColors.onErrorContainer,
          EdcHealthStatus.checking => AegisColors.onSurfaceVariant,
        };

  Color _printerToneColor(PeripheralHealthSnapshot snapshot) => snapshot.isPinging
      ? AegisColors.onSurfaceVariant
      : switch (snapshot.printerStatus) {
          PrinterStatus.paperOk => AegisColors.onSuccessContainer,
          PrinterStatus.paperOut => AegisColors.onErrorContainer,
          PrinterStatus.lidOpen => AegisColors.onWarningContainer,
          PrinterStatus.lowBattery => AegisColors.onWarningContainer,
          PrinterStatus.bluetoothTimeout => AegisColors.onErrorContainer,
        };
}

class _ModalFooter extends StatelessWidget {
  const _ModalFooter({required this.isBusy, required this.onRunQuickCheck, required this.onDone});

  final bool isBusy;
  final VoidCallback? onRunQuickCheck;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final quickCheckButton = AegisSecondaryButton(
      label: 'Run Quick Check',
      leadingIcon: Icons.refresh,
      isLoading: isBusy,
      isExpanded: true,
      onPressed: onRunQuickCheck,
    );
    final doneButton = AegisPrimaryButton(label: 'Done', onPressed: onDone);

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 420) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              quickCheckButton,
              const SizedBox(height: AegisSpacing.sm),
              doneButton,
            ],
          );
        }
        return Row(
          children: <Widget>[
            Expanded(child: quickCheckButton),
            const SizedBox(width: AegisSpacing.md),
            Expanded(child: doneButton),
          ],
        );
      },
    );
  }
}
