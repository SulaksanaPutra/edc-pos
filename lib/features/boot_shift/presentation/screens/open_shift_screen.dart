import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_docked_footer.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_responsive_scaffold.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_settings_group.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/open_shift_operator_pane.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/open_shift_pin_pane.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Screen 01A — Open Shift & Cashier PIN Authentication.
///
/// Implements the canonical `42% / 58%` tablet split (`>= 900dp`) and
/// single-column scroll with sticky bottom `Open Shift` CTA on handheld
/// (`< 900dp`). Binds identity dynamically from [OpenShiftState.identity]
/// and omits Stitch's prototype `#toast` element.
class OpenShiftScreen extends StatelessWidget {
  const OpenShiftScreen({
    super.key,
    this.onOpenTerminalHealth,
    this.onScanOperatorBadge,
    this.onAuthenticated,
    this.onGuestSelfCheckout,
  });

  /// Invoked when tapping `System Ready >`, `EDC`, or `Printer` pills (`01B`).
  final VoidCallback? onOpenTerminalHealth;

  /// Invoked when tapping the operator QR badge scan button (`02G`).
  final Future<String?> Function(BuildContext context)? onScanOperatorBadge;

  /// Invoked directly after persisting `ShiftSession(OPEN)` (route to `/register`).
  final ValueChanged<ShiftSession>? onAuthenticated;

  /// Invoked when tapping `Continue as Guest (Self-Checkout)` to enter kiosk mode.
  final VoidCallback? onGuestSelfCheckout;

  void _handleHealthTap(BuildContext context, OpenShiftState state) {
    final callback = onOpenTerminalHealth;
    if (callback != null) {
      callback();
      return;
    }
    unawaited(
      AegisModalSheet.show<void>(
        context: context,
        title: 'Terminal Health',
        maxWidth: 460,
        child: _FallbackHealthSummary(state: state),
      ),
    );
  }

  Future<void> _handleBadgeScan(BuildContext context, OpenShiftCubit cubit) async {
    final scanner = onScanOperatorBadge;
    if (scanner == null) {
      return;
    }
    final payload = await scanner(context);
    if (!context.mounted) {
      return;
    }
    if (payload != null && payload.isNotEmpty) {
      cubit.selectOperatorByBadgePayload(payload);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OpenShiftCubit, OpenShiftState>(
      listenWhen: (previous, current) =>
          previous.committedShift == null && current.committedShift != null,
      listener: (context, state) {
        final shift = state.committedShift;
        if (shift != null) {
          onAuthenticated?.call(shift);
        }
      },
      builder: (context, state) {
        final cubit = context.read<OpenShiftCubit>();
        final isTablet = MediaQuery.sizeOf(context).width >= AegisSpacing.tabletBreakpoint;

        final systemLabel = state.preFlight.isAttestationFatal
            ? 'Integrity Alert'
            : state.preFlight.isClockSkewBlocked
            ? 'Clock Skew'
            : state.preFlight.isWalDirty
            ? 'WAL Recovery'
            : 'System Ready';
        final systemTone = state.preFlight.isAttestationFatal
            ? AegisStatusTone.critical
            : (state.preFlight.isClockSkewBlocked || state.preFlight.isWalDirty)
            ? AegisStatusTone.warning
            : AegisStatusTone.neutral;

        final topBar = AegisTopStatusBar.preShift(
          storeName: state.identity.storeName,
          branchCode: state.identity.branchCode,
          terminalId: state.identity.terminalId,
          systemStatusLabel: systemLabel,
          systemStatusTone: systemTone,
          onSystemStatusTap: () => _handleHealthTap(context, state),
          edcStatusLabel: state.peripherals.edcConnected ? 'EDC' : 'EDC Offline',
          edcStatusTone: state.peripherals.edcConnected
              ? AegisStatusTone.neutral
              : AegisStatusTone.critical,
          onEdcStatusTap: () => _handleHealthTap(context, state),
          printerStatusLabel: state.peripherals.isPrinterReady ? 'Printer' : 'Printer Fault',
          printerStatusTone: state.peripherals.isPrinterReady
              ? AegisStatusTone.neutral
              : AegisStatusTone.warning,
          onPrinterStatusTap: () => _handleHealthTap(context, state),
        );

        final leftPane = OpenShiftOperatorPane(
          state: state,
          onSelectOperator: cubit.selectOperator,
          onScanBadge: () => unawaited(_handleBadgeScan(context, cubit)),
          onSelectDefaultFloat: cubit.selectDefaultFloat,
          onSelectPriorDropFloat: cubit.selectPriorDropFloat,
          onCustomFloatChanged: cubit.setOpeningFloatMinor,
          onGuestSelfCheckout: onGuestSelfCheckout,
        );

        final openShiftCta = AegisPrimaryButton(
          key: const ValueKey<String>('open-shift-cta'),
          label: 'Open Shift',
          isEnabled: state.canOpenShift,
          isLoading: state.isSubmitting,
          onPressed: () => unawaited(cubit.submitOpenShift()),
        );

        final rightPane = OpenShiftPinPane(
          state: state,
          showCtaInsideCard: isTablet,
          openShiftCta: openShiftCta,
          onDigitPressed: cubit.appendDigit,
          onBackspace: cubit.backspacePin,
          onClear: cubit.clearPin,
          onToggleRandomize: cubit.toggleRandomizeDigits,
          onResyncClock: () => unawaited(cubit.resyncClock()),
        );

        return AegisResponsiveScaffold(
          topBar: topBar,
          primaryFlex: 42,
          secondaryFlex: 58,
          primaryPane: SingleChildScrollView(child: leftPane),
          secondaryPane: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(child: rightPane),
              ),
            ),
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                leftPane,
                const SizedBox(height: AegisSpacing.lg),
                rightPane,
              ],
            ),
          ),
          bottomDock: isTablet
              ? null
              : AegisDockedFooter(
                  padding: const EdgeInsets.all(AegisSpacing.lg),
                  child: openShiftCta,
                ),
        );
      },
    );
  }
}

class _FallbackHealthSummary extends StatelessWidget {
  const _FallbackHealthSummary({required this.state});

  final OpenShiftState state;

  @override
  Widget build(BuildContext context) {
    final pf = state.preFlight;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AegisSettingsGroup(
          header: 'CORE INTEGRITY CHECKS',
          children: <Widget>[
            ListTile(
              title: const Text('Device Integrity'),
              trailing: Text(pf.deviceTrusted ? 'Verified' : 'Violation'),
            ),
            ListTile(
              title: const Text('Hardware & SIM Binding'),
              trailing: Text(pf.simBound ? 'Matched' : 'Mismatch'),
            ),
            ListTile(
              title: const Text('Server Clock Sync'),
              trailing: Text(pf.isClockSkewBlocked ? 'Skew > 2.0s' : 'Synced'),
            ),
            ListTile(
              title: const Text('Transaction Journal (WAL)'),
              trailing: Text(pf.isWalDirty ? '${pf.unresolvedWalCount} unresolved' : 'Clean'),
            ),
          ],
        ),
        const SizedBox(height: AegisSpacing.lg),
        AegisSettingsGroup(
          header: 'HARDWARE PERIPHERALS',
          children: <Widget>[
            ListTile(title: const Text('EDC Terminal'), trailing: Text(state.peripherals.edcLabel)),
            ListTile(
              title: const Text('Receipt Printer'),
              trailing: Text(state.peripherals.printerLabel),
            ),
          ],
        ),
      ],
    );
  }
}
