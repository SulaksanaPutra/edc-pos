import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/boot_recovery_helper.dart';
import 'package:pos/core/routing/hosts/language_picker_helper.dart';
import 'package:pos/core/routing/hosts/reseller_booking_helper.dart';
import 'package:pos/core/routing/hosts/reseller_sign_in_helper.dart';
import 'package:pos/core/routing/hosts/shift_resume_helper.dart';
import 'package:pos/core/routing/hosts/split_payment_helper.dart';
import 'package:pos/core/routing/hosts/terminal_health_sheet_helper.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/shells/barcode_and_qr_scanner_modal.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class BootRouteHost extends StatefulWidget {
  const BootRouteHost({required this.locator, required this.coordinator, super.key});

  final GetIt locator;
  final AppRouteCoordinator coordinator;

  @override
  State<BootRouteHost> createState() => _BootRouteHostState();
}

class _BootRouteHostState extends State<BootRouteHost> {
  late final OpenShiftBloc _openShiftBloc;
  StreamSubscription<SyncResult>? _syncSubscription;
  bool _isStartupDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _openShiftBloc = OpenShiftBloc(
      walRepository: widget.locator<WalRepositoryPort>(),
      attestationPort: widget.locator<AttestationPort>(),
      dualClock: widget.locator<DualClock>(),
      initialIdentity: const OpenShiftTerminalIdentity(
        storeName: '',
        branchCode: '',
        terminalId: '',
      ),
      pinVerifier: widget.locator.isRegistered<PinHashVerifier>()
          ? widget.locator<PinHashVerifier>()
          : null,
      attemptLog: widget.locator<PinAttemptLog>(),
    );
    _openShiftBloc.add(const OpenShiftInitialized());
    if (widget.locator.isRegistered<MasterDataSyncPort>()) {
      _syncSubscription = widget.locator<MasterDataSyncPort>().dataChangedStream.listen((_) {
        if (mounted && !_openShiftBloc.isClosed) {
          _openShiftBloc.add(const OpenShiftInitialized());
        }
      });
    }
  }

  @override
  void dispose() {
    unawaited(_syncSubscription?.cancel());
    unawaited(_openShiftBloc.close());
    super.dispose();
  }

  Future<void> _handleStartup(BuildContext context, OpenShiftState state) async {
    if (_isStartupDialogOpen) {
      return;
    }
    _isStartupDialogOpen = true;
    final locator = widget.locator;
    try {
      await _recoverPreviousSession(context, state);
    } finally {
      _isStartupDialogOpen = false;
    }
    await createMissingResellerBookings(locator);
  }

  Future<void> _recoverPreviousSession(BuildContext context, OpenShiftState state) async {
    final hasClosedSplit = await closeOpenSplitPayments(widget.locator);
    final wasRecoveryShown =
        state.preFlight.isWalDirty &&
        context.mounted &&
        await showBootRecoveryIfNeeded(
          context,
          widget.locator,
          terminalId: state.identity.terminalId,
        );
    if (hasClosedSplit || wasRecoveryShown) {
      if (mounted && !_openShiftBloc.isClosed) {
        _openShiftBloc.add(const OpenShiftInitialized());
      }
      return;
    }
    if (state.canResumeShift && context.mounted) {
      await resumeOpenShift(context, widget.locator, widget.coordinator);
    }
  }

  Future<void> _enterGuestSelfCheckout(BuildContext context) async {
    try {
      final wal = widget.locator<WalRepositoryPort>();
      final clock = widget.locator<DualClock>();
      final masterDataSync = widget.locator.isRegistered<MasterDataSyncPort>()
          ? widget.locator<MasterDataSyncPort>()
          : null;

      final config = masterDataSync != null
          ? await masterDataSync.ensureGuestSelfCheckoutReady()
          : await wal.getTerminalConfig();
      final guestOperator = masterDataSync?.guestSelfCheckoutOperator;
      if (config == null || guestOperator == null) {
        if (context.mounted) {
          PosToast.show(
            context,
            message: context.strings.bootShift.selfCheckoutNotReady,
            tone: PosToastTone.warning,
          );
        }
        return;
      }

      final existingShift = await wal.getActiveShift();
      if (existingShift != null && !existingShift.isGuestShift) {
        if (context.mounted) {
          PosToast.show(
            context,
            message: context.strings.notices.text(const Notice(NoticeCode.shiftAlreadyOpen)),
            tone: PosToastTone.warning,
          );
        }
        return;
      }
      final ShiftSession shift;
      if (existingShift != null && existingShift.status != ShiftStatus.closed) {
        shift = existingShift;
      } else {
        final nowWallMs = clock.serverSyncedMs;
        final nowMonoMs = clock.monotonicMs;
        shift = ShiftSession(
          id: '${ShiftSession.guestIdPrefix}$nowWallMs',
          terminalId: config.terminalId,
          batchNumber: await wal.getNextBatchNumber(),
          batchStatus: BatchStatus.open,
          ownerOperatorId: guestOperator.id,
          activeOperatorId: guestOperator.id,
          openingFloatMinor: Money.zero(config.moneySettings.currency),
          status: ShiftStatus.open,
          openedAtServerMs: nowWallMs,
          openedAtMonotonicMs: nowMonoMs,
        );
        await wal.saveShiftSession(shift);
      }

      widget.coordinator
        ..accessMode = AccessMode.selfCheckout
        ..activeShift = shift
        ..activeOperator = guestOperator
        ..terminalConfig = config;

      if (context.mounted) {
        context.go(Routes.register);
      }
    } on Object {
      if (context.mounted) {
        PosToast.show(
          context,
          message: context.strings.bootShift.selfCheckoutFailed,
          tone: PosToastTone.warning,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<OpenShiftBloc>.value(
      value: _openShiftBloc,
      child: BlocListener<OpenShiftBloc, OpenShiftState>(
        listenWhen: (previous, current) =>
            previous.preFlight.isChecking && !current.preFlight.isChecking,
        listener: (listenerContext, state) {
          if (state.committedShift == null) {
            unawaited(_handleStartup(context, state));
          }
        },
        child: OpenShiftScreen(
          onOpenTerminalHealth: () =>
              unawaited(showTerminalHealthSheet(context, widget.locator, widget.coordinator)),
          onLanguageTap: () => unawaited(showLanguagePicker(context, widget.coordinator)),
          onGuestSelfCheckout: () => unawaited(_enterGuestSelfCheckout(context)),
          onResellerSignIn: allowsResellerSales(widget.locator)
              ? () => unawaited(signInReseller(context, widget.locator, widget.coordinator))
              : null,
          onScanOperatorBadge: (scanContext) async {
            final operators = await widget.locator<WalRepositoryPort>().getActiveOperators();
            if (!scanContext.mounted) {
              return null;
            }
            final result = await BarcodeAndQrScannerModal.show(
              context: scanContext,
              mode: ScannerMode.operatorBadgeScan,
              operators: operators,
              onScanResult: (res) => Navigator.of(scanContext).pop(res),
              onClose: () => Navigator.of(scanContext).pop(),
            );
            return result?.rawPayload;
          },
          onAuthenticated: (shift) async {
            widget.coordinator
              ..accessMode = AccessMode.cashierAdmin
              ..activeShift = shift;
            final wal = widget.locator<WalRepositoryPort>();
            widget.coordinator.terminalConfig = await wal.getTerminalConfig();
            final operators = await wal.getActiveOperators();
            widget.coordinator.activeOperator = operators
                .where((op) => op.id == shift.activeOperatorId)
                .firstOrNull;
            if (context.mounted) {
              context.go(Routes.register);
            }
          },
        ),
      ),
    );
  }
}
