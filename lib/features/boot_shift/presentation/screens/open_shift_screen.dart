import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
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
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_snapshot.dart';

class OpenShiftScreen extends StatelessWidget {
  const OpenShiftScreen({
    super.key,
    this.onOpenTerminalHealth,
    this.onScanOperatorBadge,
    this.onAuthenticated,
    this.onGuestSelfCheckout,
    this.onResellerSignIn,
    this.onLanguageTap,
  });

  final VoidCallback? onOpenTerminalHealth;

  final Future<String?> Function(BuildContext context)? onScanOperatorBadge;

  final ValueChanged<ShiftSession>? onAuthenticated;

  final VoidCallback? onGuestSelfCheckout;
  final VoidCallback? onResellerSignIn;
  final VoidCallback? onLanguageTap;

  void _handleHealthTap(BuildContext context, OpenShiftState state) {
    final callback = onOpenTerminalHealth;
    if (callback != null) {
      callback();
      return;
    }
    unawaited(
      PosModalSheet.show<void>(
        context: context,
        title: context.strings.bootShift.terminalHealth,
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
            ? context.strings.bootShift.integrityAlert
            : !state.peripherals.edcConnected
            ? context.strings.bootShift.edcOffline
            : state.preFlight.isClockSkewBlocked
            ? context.strings.bootShift.clockSkew
            : state.preFlight.isWalDirty
            ? context.strings.bootShift.paymentRecovery
            : !state.peripherals.isPrinterReady
            ? context.strings.bootShift.printerFault
            : context.strings.common.systemReady;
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
          onLanguageTap: onLanguageTap,
        );

        final leftPane = OpenShiftOperatorPane(
          state: state,
          onSelectOperator: (operator) => bloc.add(OpenShiftOperatorSelected(operator)),
          onScanBadge: () => unawaited(_handleBadgeScan(context, bloc)),
          onSelectDefaultFloat: () => bloc.add(const OpenShiftDefaultFloatSelected()),
          onSelectPriorDropFloat: () => bloc.add(const OpenShiftPriorDropFloatSelected()),
          onCustomFloatChanged: (amount) => bloc.add(OpenShiftOpeningFloatChanged(amount)),
          onGuestSelfCheckout: onGuestSelfCheckout,
          onResellerSignIn: onResellerSignIn,
        );

        final openShiftCta = PosPrimaryButton(
          key: const ValueKey<String>('open-shift-cta'),
          label: context.strings.bootShift.openShift,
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
                if (state.isPinPadLocked) ...<Widget>[SizedBox(height: Spacing.lg), rightPane],
              ],
            ),
          ),
          bottomDock: isTablet
              ? null
              : PosDockedFooter(
                  padding: EdgeInsets.all(Spacing.lg),
                  child: PosPrimaryButton(
                    key: const ValueKey<String>('open-shift-login-cta'),
                    label: context.strings.bootShift.login,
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
    final peripheralHealth = PeripheralHealthSnapshot(
      edcStatus: state.peripherals.edcConnected
          ? EdcHealthStatus.connected
          : EdcHealthStatus.disconnected,
      printerStatus: state.peripherals.printerStatus,
      edcModelLabel: state.peripherals.edcModel,
      printerModelLabel: state.peripherals.printerModel,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        PosSettingsGroup(
          header: context.strings.bootShift.coreChecks.toUpperCase(),
          children: <Widget>[
            KeyValueRow(
              label: context.strings.bootShift.deviceIntegrity,
              value: pf.deviceTrusted
                  ? context.strings.bootShift.verified
                  : context.strings.bootShift.violation,
            ),
            KeyValueRow(
              label: context.strings.bootShift.simBinding,
              value: pf.simBound
                  ? context.strings.bootShift.matched
                  : context.strings.bootShift.mismatch,
            ),
            KeyValueRow(
              label: context.strings.bootShift.clockSync,
              value: pf.isClockSkewBlocked
                  ? context.strings.bootShift.skewOver
                  : context.strings.bootShift.synced,
            ),
            KeyValueRow(
              label: context.strings.bootShift.transactionJournal,
              value: pf.isWalDirty
                  ? context.strings.bootShift.unresolved(pf.unresolvedWalCount)
                  : context.strings.bootShift.clean,
            ),
          ],
        ),
        SizedBox(height: Spacing.lg),
        PosSettingsGroup(
          header: context.strings.bootShift.peripherals.toUpperCase(),
          children: <Widget>[
            KeyValueRow(
              label: context.strings.bootShift.edcTerminal,
              value: peripheralHealth.edcDisplayLabel(context.strings.bootShift),
            ),
            KeyValueRow(
              label: context.strings.bootShift.receiptPrinter,
              value: peripheralHealth.printerDisplayLabel(
                context.strings.bootShift,
                context.strings.receipt,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
