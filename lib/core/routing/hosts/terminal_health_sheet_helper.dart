import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/overlays/pos_modal_sheet.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';
import 'package:pos/core/ui/primitives/pos_destructive_button.dart';
import 'package:pos/core/ui/primitives/pos_secondary_button.dart';
import 'package:pos/features/boot_shift/presentation/widgets/database_sync_health_section.dart';
import 'package:pos/features/boot_shift/presentation/widgets/sqlite_reprovision_progress_dialog.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_snapshot.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

Future<void> _confirmAndHardRepopulateSqlite(
  BuildContext context,
  GetIt locator,
  AppRouteCoordinator coordinator,
) async {
  if (!locator.isRegistered<MasterDataSyncPort>()) {
    return;
  }
  final confirmed = await PosModalSheet.show<bool>(
    context: context,
    title: 'Hard Repopulate SQLite',
    maxWidth: 460,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const Text(
          'This will wipe all local SQLite tables (shifts, orders, catalog, operators) '
          'and re-fetch fresh master data from the BFF API. Continue?',
          style: PosTypography.bodyMd,
        ),
        const SizedBox(height: Spacing.lg),
        Row(
          children: <Widget>[
            Expanded(
              child: PosSecondaryButton(
                label: 'Cancel',
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: PosDestructiveButton(
                label: 'Hard Repopulate',
                onPressed: () => Navigator.of(context).pop(true),
              ),
            ),
          ],
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) {
    return;
  }

  final masterDataSync = locator<MasterDataSyncPort>();
  final result = await SqliteReprovisionProgressDialog.runWithProgress(
    context: context,
    masterDataSync: masterDataSync,
    action: masterDataSync.hardRepopulateDatabase,
  );
  if (!context.mounted) {
    return;
  }

  PosToast.show(
    context,
    message: result.succeeded
        ? 'SQLite hard repopulated (${result.catalogItemCount} items, ${result.operatorCount} operators).'
        : (result.errorMessage ?? 'Hard repopulate failed.'),
    tone: result.succeeded ? PosToastTone.success : PosToastTone.warning,
  );

  if (result.succeeded && coordinator.activeShift != null) {
    coordinator.clearSession();
    context.go(Routes.boot);
  }
}

Future<void> showTerminalHealthSheet(
  BuildContext context,
  GetIt locator,
  AppRouteCoordinator coordinator,
) async {
  final walRepository = locator<WalRepositoryPort>();
  final attestation = locator<AttestationPort>();
  final edcDriver = locator<EdcDriverPort>();
  final printer = locator<ReceiptPrinterPort>();
  final masterDataSync = locator.isRegistered<MasterDataSyncPort>()
      ? locator<MasterDataSyncPort>()
      : null;

  final integrityNotifier = ValueNotifier<TerminalIntegritySnapshot>(
    const TerminalIntegritySnapshot.nominal(),
  );
  final peripheralNotifier = ValueNotifier<PeripheralHealthSnapshot>(
    const PeripheralHealthSnapshot.nominal(),
  );
  final syncStatusNotifier = masterDataSync == null
      ? null
      : ValueNotifier<RealtimeSyncStatus>(masterDataSync.currentRealtimeStatus);
  final syncSub = masterDataSync?.realtimeStatusStream.listen((status) {
    syncStatusNotifier?.value = status;
  });

  Future<void> runCheck() async {
    final attResult = await attestation.verifyIntegrity();
    final unresolved = await walRepository.getUnresolvedLegs();
    final edcConnected = await edcDriver.checkConnection();
    final printerStatus = await printer.getStatus();
    final activePrinter = await printer.getActivePrinter();
    integrityNotifier.value = TerminalIntegritySnapshot(
      deviceIntegrity: attResult.isDeviceTrusted
          ? IntegrityCheckStatus.verified
          : IntegrityCheckStatus.failed,
      hardwareSimBinding: attResult.isSimBound
          ? IntegrityCheckStatus.verified
          : IntegrityCheckStatus.failed,
      serverClockDriftMs: attResult.deviceClockDriftMs,
      walUnresolvedCount: unresolved.length,
      attestationTtlHours: 24,
    );
    peripheralNotifier.value = PeripheralHealthSnapshot(
      edcStatus: edcConnected ? EdcHealthStatus.connected : EdcHealthStatus.disconnected,
      edcModelLabel: edcConnected ? 'Connected EDC Terminal' : 'EDC Terminal Offline',
      printerStatus: printerStatus,
      printerModelLabel: activePrinter?.name ?? 'ESC/POS',
    );
  }

  unawaited(runCheck());
  await TerminalHealthModal.show(
    context: context,
    integrityListenable: integrityNotifier,
    peripheralsListenable: peripheralNotifier,
    onRunQuickCheck: () => unawaited(runCheck()),
    extraSection: syncStatusNotifier != null && masterDataSync != null
        ? DatabaseSyncHealthSection(
            statusListenable: syncStatusNotifier,
            onSyncNow: () => unawaited(masterDataSync.syncMasterData()),
            onHardRepopulateSqlite: () {
              Navigator.of(context).maybePop();
              unawaited(_confirmAndHardRepopulateSqlite(context, locator, coordinator));
            },
          )
        : null,
  );
  await syncSub?.cancel();
  syncStatusNotifier?.dispose();
  integrityNotifier.dispose();
  peripheralNotifier.dispose();
}
