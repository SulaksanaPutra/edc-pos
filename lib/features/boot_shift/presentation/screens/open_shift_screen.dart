import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_tokens.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_responsive_scaffold.dart';
import 'package:aegistill_mpos/core/ui/layout/aegis_top_status_bar.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_modal_sheet.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_callout_banner.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_icon_badge.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_numeric_keypad.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_primary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_secondary_button.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_settings_group.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/opening_float_card.dart';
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
  });

  /// Invoked when tapping `System Ready >`, `EDC`, or `Printer` pills (`01B`).
  final VoidCallback? onOpenTerminalHealth;

  /// Invoked when tapping the operator QR badge scan button (`02G`).
  final Future<String?> Function(BuildContext context)? onScanOperatorBadge;

  /// Invoked directly after persisting `ShiftSession(OPEN)` (route to `/register`).
  final ValueChanged<ShiftSession>? onAuthenticated;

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
            : AegisStatusTone.ready;

        final topBar = AegisTopStatusBar.preShift(
          storeName: state.identity.storeName,
          branchCode: state.identity.branchCode,
          terminalId: state.identity.terminalId,
          systemStatusLabel: systemLabel,
          systemStatusTone: systemTone,
          onSystemStatusTap: () => _handleHealthTap(context, state),
          edcStatusLabel: state.peripherals.edcConnected ? 'EDC' : 'EDC Offline',
          edcStatusTone: state.peripherals.edcConnected
              ? AegisStatusTone.ready
              : AegisStatusTone.critical,
          onEdcStatusTap: () => _handleHealthTap(context, state),
          printerStatusLabel: state.peripherals.isPrinterReady ? 'Printer' : 'Printer Fault',
          printerStatusTone: state.peripherals.isPrinterReady
              ? AegisStatusTone.ready
              : AegisStatusTone.warning,
          onPrinterStatusTap: () => _handleHealthTap(context, state),
        );

        final leftPane = _OperatorAndFloatPane(
          state: state,
          onSelectOperator: cubit.selectOperator,
          onScanBadge: () => unawaited(_handleBadgeScan(context, cubit)),
          onSelectDefaultFloat: cubit.selectDefaultFloat,
          onSelectPriorDropFloat: cubit.selectPriorDropFloat,
          onCustomFloatChanged: cubit.setOpeningFloatMinor,
        );

        final openShiftCta = AegisPrimaryButton(
          key: const ValueKey<String>('open-shift-cta'),
          label: 'Open Shift',
          isEnabled: state.canOpenShift,
          isLoading: state.isSubmitting,
          onPressed: () => unawaited(cubit.submitOpenShift()),
        );

        final rightPane = _PinAuthPane(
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
          secondaryPane: SingleChildScrollView(child: rightPane),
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
              : Container(
                  padding: const EdgeInsets.all(AegisSpacing.lg),
                  decoration: const BoxDecoration(
                    color: AegisColors.surfaceContainer,
                    border: Border(top: BorderSide(color: AegisColors.outlineVariant)),
                  ),
                  child: openShiftCta,
                ),
        );
      },
    );
  }
}

class _OperatorAndFloatPane extends StatelessWidget {
  const _OperatorAndFloatPane({
    required this.state,
    required this.onSelectOperator,
    required this.onScanBadge,
    required this.onSelectDefaultFloat,
    required this.onSelectPriorDropFloat,
    required this.onCustomFloatChanged,
  });

  final OpenShiftState state;
  final ValueChanged<Operator> onSelectOperator;
  final VoidCallback onScanBadge;
  final VoidCallback onSelectDefaultFloat;
  final VoidCallback onSelectPriorDropFloat;
  final ValueChanged<int> onCustomFloatChanged;

  @override
  Widget build(BuildContext context) {
    final selected = state.selectedOperator;
    final errorText = state.errorMessage;

    return AegisSurfaceCard(
      padding: const EdgeInsets.all(AegisSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Text('Open Shift', style: AegisTypography.headlineLg),
          const SizedBox(height: AegisSpacing.xs),
          Text(
            'Verify your profile and starting drawer float to begin.',
            style: AegisTypography.bodyMd.copyWith(color: AegisColors.onSurfaceVariant),
          ),
          const SizedBox(height: AegisSpacing.section),
          Text(
            'OPERATOR',
            style: AegisTypography.labelSm.copyWith(
              color: AegisColors.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: AegisSpacing.sm),
          Row(
            children: <Widget>[
              Expanded(
                child: DropdownButtonFormField<Operator>(
                  key: const ValueKey<String>('operator-dropdown'),
                  initialValue: selected,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(borderRadius: AegisRadii.controlRadius),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AegisSpacing.md,
                      vertical: AegisSpacing.sm,
                    ),
                  ),
                  items: <DropdownMenuItem<Operator>>[
                    for (final op in state.operators)
                      DropdownMenuItem<Operator>(
                        value: op,
                        child: Text(
                          op.displayName,
                          overflow: TextOverflow.ellipsis,
                          style: AegisTypography.bodyMd,
                        ),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      onSelectOperator(value);
                    }
                  },
                ),
              ),
              const SizedBox(width: AegisSpacing.sm),
              SizedBox(
                width: 48,
                height: 48,
                child: IconButton(
                  key: const ValueKey<String>('operator-badge-scan-btn'),
                  tooltip: 'Scan staff badge QR',
                  style: IconButton.styleFrom(
                    backgroundColor: AegisColors.primaryContainer,
                    foregroundColor: AegisColors.onPrimaryContainer,
                    shape: const RoundedRectangleBorder(borderRadius: AegisRadii.controlRadius),
                  ),
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  onPressed: onScanBadge,
                ),
              ),
            ],
          ),
          const SizedBox(height: AegisSpacing.xl),
          OpeningFloatCard(
            openingFloatMinor: state.openingFloatMinor,
            defaultFloatMinor: state.defaultFloatMinor,
            priorDropMinor: state.effectivePriorDropMinor,
            onSelectDefault: onSelectDefaultFloat,
            onSelectPriorDrop: onSelectPriorDropFloat,
            onCustomFloatChanged: onCustomFloatChanged,
          ),
          if (errorText != null) ...<Widget>[
            const SizedBox(height: AegisSpacing.lg),
            AegisCalloutBanner(
              tone: AegisCalloutTone.critical,
              title: errorText,
              isLiveRegion: true,
            ),
          ],
        ],
      ),
    );
  }
}

class _PinAuthPane extends StatelessWidget {
  const _PinAuthPane({
    required this.state,
    required this.showCtaInsideCard,
    required this.openShiftCta,
    required this.onDigitPressed,
    required this.onBackspace,
    required this.onClear,
    required this.onToggleRandomize,
    required this.onResyncClock,
  });

  final OpenShiftState state;
  final bool showCtaInsideCard;
  final Widget openShiftCta;
  final ValueChanged<String> onDigitPressed;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onToggleRandomize;
  final VoidCallback onResyncClock;

  @override
  Widget build(BuildContext context) {
    if (state.preFlight.isAttestationFatal) {
      return AegisSurfaceCard(
        padding: const EdgeInsets.all(AegisSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(
              child: AegisIconBadge(
                icon: Icons.gpp_bad_outlined,
                tone: AegisIconBadgeTone.criticalSoft,
                size: AegisIconBadgeSize.xl,
              ),
            ),
            const SizedBox(height: AegisSpacing.lg),
            AegisCalloutBanner(
              key: const ValueKey<String>('fatal-attestation-banner'),
              tone: AegisCalloutTone.critical,
              title: 'Security Violation: Tampered Device',
              message:
                  state.preFlight.failureReason ??
                  'Hardware attestation or SIM binding failed. Defensive zeroization is active and this terminal is locked.',
              isLiveRegion: true,
            ),
          ],
        ),
      );
    }

    if (state.preFlight.isClockSkewBlocked) {
      return AegisSurfaceCard(
        padding: const EdgeInsets.all(AegisSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const Center(
              child: AegisIconBadge(
                icon: Icons.schedule_rounded,
                tone: AegisIconBadgeTone.warningSoft,
                size: AegisIconBadgeSize.xl,
              ),
            ),
            const SizedBox(height: AegisSpacing.lg),
            AegisCalloutBanner(
              key: const ValueKey<String>('clock-skew-banner'),
              tone: AegisCalloutTone.critical,
              title: 'Clock Skew Exceeds Policy (>2.0s)',
              message:
                  'Terminal clock drift is ${state.preFlight.clockDriftMs}ms. Resync server clock to unlock authentication.',
              isLiveRegion: true,
              action: AegisSecondaryButton(
                key: const ValueKey<String>('resync-clock-btn'),
                label: 'Resync Server Clock',
                onPressed: onResyncClock,
              ),
            ),
          ],
        ),
      );
    }

    return AegisSurfaceCard(
      padding: const EdgeInsets.all(AegisSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Expanded(child: Text('Enter 6-Digit Passcode', style: AegisTypography.titleMd)),
              AegisSecondaryButton(
                key: const ValueKey<String>('keypad-shuffle-toggle'),
                label: state.randomizeDigits ? 'Shuffled' : 'Shuffle',
                leadingIcon: Icons.shuffle_rounded,
                onPressed: onToggleRandomize,
              ),
            ],
          ),
          const SizedBox(height: AegisSpacing.xl),
          Center(
            child: AegisPinDots(
              enteredLength: state.enteredPin.length,
              hasError: state.pinError != null,
              errorMessage: state.pinError,
              shakeKey: state.shakeKey,
            ),
          ),
          const SizedBox(height: AegisSpacing.xl),
          Center(
            child: AegisNumericKeypad(
              randomizeDigits: state.randomizeDigits,
              shuffleSeed: state.shuffleSeed,
              onDigitPressed: onDigitPressed,
              onBackspace: onBackspace,
              onClear: onClear,
            ),
          ),
          if (showCtaInsideCard) ...<Widget>[const SizedBox(height: AegisSpacing.xl), openShiftCta],
        ],
      ),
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
