import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/layout/pos_docked_footer.dart';
import 'package:pos/core/ui/layout/pos_responsive_scaffold.dart';
import 'package:pos/core/ui/layout/pos_top_status_bar.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_settings_group.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';
import 'package:pos/features/boot_shift/presentation/widgets/open_shift_operator_pane.dart';
import 'package:pos/features/boot_shift/presentation/widgets/open_shift_pin_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/open_shift_pin_pane.dart';

class OpenShiftScreen extends StatelessWidget {
  const OpenShiftScreen({
    super.key,
    this.onOpenTerminalHealth,
    this.onScanOperatorBadge,
    this.onAuthenticated,
    this.onGuestSelfCheckout,
  });

  final VoidCallback? onOpenTerminalHealth;

  final Future<String?> Function(BuildContext context)? onScanOperatorBadge;

  final ValueChanged<ShiftSession>? onAuthenticated;

  final VoidCallback? onGuestSelfCheckout;

  void _handleHealthTap(BuildContext context, OpenShiftState state) {
    final callback = onOpenTerminalHealth;
    if (callback != null) {
      callback();
      return;
    }
    unawaited(
      PosModalSheet.show<void>(
        context: context,
        title: 'Terminal Health',
        maxWidth: 460,
        child: _FallbackHealthSummary(state: state),
      ),
    );
  }

  Future<void> _handleBadgeScan(BuildContext context, OpenShiftBloc bloc) async {
    final scanner = onScanOperatorBadge;
    if (scanner == null) {
      return;
    }
    final payload = await scanner(context);
    if (!context.mounted) {
      return;
    }
    if (payload != null && payload.isNotEmpty) {
      bloc.add(OpenShiftBadgePayloadScanned(payload));
    }
  }

  Future<void> _openPasscodeModal(BuildContext context, OpenShiftBloc bloc) {
    return OpenShiftPinModal.show(context, bloc);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OpenShiftBloc, OpenShiftState>(
      listenWhen: (previous, current) =>
          previous.committedShift == null && current.committedShift != null,
      listener: (context, state) {
        final shift = state.committedShift;
        if (shift != null) {
          onAuthenticated?.call(shift);
        }
      },
      builder: (context, state) {
        final bloc = context.read<OpenShiftBloc>();
        final isTablet = PosResponsiveScaffold.isTabletWidth(MediaQuery.sizeOf(context).width);

        final systemLabel = state.preFlight.isAttestationFatal
            ? 'Integrity Alert'
            : !state.peripherals.edcConnected
            ? 'EDC Offline'
            : state.preFlight.isClockSkewBlocked
            ? 'Clock Skew'
            : state.preFlight.isWalDirty
            ? 'WAL Recovery'
            : !state.peripherals.isPrinterReady
            ? 'Printer Fault'
            : 'System Ready';
        final systemTone = (state.preFlight.isAttestationFatal || !state.peripherals.edcConnected)
            ? StatusTone.critical
            : (state.preFlight.isClockSkewBlocked ||
                  state.preFlight.isWalDirty ||
                  !state.peripherals.isPrinterReady)
            ? StatusTone.warning
            : StatusTone.neutral;

        final topBar = PosTopStatusBar.preShift(
          storeName: state.identity.storeName,
          branchCode: state.identity.branchCode,
          terminalId: state.identity.terminalId,
          systemStatusLabel: systemLabel,
          systemStatusTone: systemTone,
          onSystemStatusTap: () => _handleHealthTap(context, state),
        );

        final leftPane = OpenShiftOperatorPane(
          state: state,
          onSelectOperator: (operator) => bloc.add(OpenShiftOperatorSelected(operator)),
          onScanBadge: () => unawaited(_handleBadgeScan(context, bloc)),
          onSelectDefaultFloat: () => bloc.add(const OpenShiftDefaultFloatSelected()),
          onSelectPriorDropFloat: () => bloc.add(const OpenShiftPriorDropFloatSelected()),
          onCustomFloatChanged: (amount) => bloc.add(OpenShiftOpeningFloatChanged(amount)),
          onGuestSelfCheckout: onGuestSelfCheckout,
        );

        final openShiftCta = PosPrimaryButton(
          key: const ValueKey<String>('open-shift-cta'),
          label: 'Open Shift',
          isEnabled: state.canOpenShift,
          isLoading: state.isSubmitting,
          onPressed: () => bloc.add(const OpenShiftSubmitted()),
        );

        final rightPane = OpenShiftPinPane(
          state: state,
          showCtaInsideCard: isTablet,
          openShiftCta: openShiftCta,
          onDigitPressed: (digit) => bloc.add(OpenShiftPinDigitPressed(digit)),
          onBackspace: () => bloc.add(const OpenShiftPinBackspacePressed()),
          onClear: () => bloc.add(const OpenShiftPinCleared()),
          onToggleRandomize: () => bloc.add(const OpenShiftRandomizeDigitsToggled()),
          onResyncClock: () => bloc.add(const OpenShiftClockResyncRequested()),
        );

        return PosResponsiveScaffold(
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
                if (state.isPinPadLocked) ...<Widget>[
                  const SizedBox(height: Spacing.lg),
                  rightPane,
                ],
              ],
            ),
          ),
          bottomDock: isTablet
              ? null
              : PosDockedFooter(
                  padding: const EdgeInsets.all(Spacing.lg),
                  child: PosPrimaryButton(
                    key: const ValueKey<String>('open-shift-login-cta'),
                    label: 'Login',
                    isEnabled: state.canProceedToPin,
                    isLoading: state.isSubmitting,
                    onPressed: () => unawaited(_openPasscodeModal(context, bloc)),
                  ),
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
        PosSettingsGroup(
          header: 'CORE INTEGRITY CHECKS',
          children: <Widget>[
            KeyValueRow(
              label: 'Device Integrity',
              value: pf.deviceTrusted ? 'Verified' : 'Violation',
            ),
            KeyValueRow(
              label: 'Hardware & SIM Binding',
              value: pf.simBound ? 'Matched' : 'Mismatch',
            ),
            KeyValueRow(
              label: 'Server Clock Sync',
              value: pf.isClockSkewBlocked ? 'Skew > 2.0s' : 'Synced',
            ),
            KeyValueRow(
              label: 'Transaction Journal (WAL)',
              value: pf.isWalDirty ? '${pf.unresolvedWalCount} unresolved' : 'Clean',
            ),
          ],
        ),
        const SizedBox(height: Spacing.lg),
        PosSettingsGroup(
          header: 'HARDWARE PERIPHERALS',
          children: <Widget>[
            KeyValueRow(label: 'EDC Terminal', value: state.peripherals.edcLabel),
            KeyValueRow(label: 'Receipt Printer', value: state.peripherals.printerLabel),
          ],
        ),
      ],
    );
  }
}
