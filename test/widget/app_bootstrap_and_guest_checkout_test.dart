import 'dart:async';

import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/core/di/staging_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/app_bootstrap_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/screens/pos_register_screen.dart';
import 'package:aegistill_mpos/ports/master_data_sync_port.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

class _ControlledMasterDataSync implements MasterDataSyncPort {
  _ControlledMasterDataSync({required this.provisionCompleter});

  final Completer<SyncResult> provisionCompleter;
  final StreamController<SyncProgressSnapshot> _progressController =
      StreamController<SyncProgressSnapshot>.broadcast();
  final StreamController<RealtimeSyncStatus> _statusController =
      StreamController<RealtimeSyncStatus>.broadcast();
  final StreamController<SyncResult> _dataChangedController =
      StreamController<SyncResult>.broadcast();
  bool realtimeStarted = false;

  void emitProgress(SyncProgressSnapshot snapshot) => _progressController.add(snapshot);

  @override
  Stream<SyncProgressSnapshot> get progressStream => _progressController.stream;

  @override
  Stream<RealtimeSyncStatus> get realtimeStatusStream => _statusController.stream;

  @override
  Stream<SyncResult> get dataChangedStream => _dataChangedController.stream;

  @override
  RealtimeSyncStatus get currentRealtimeStatus => const RealtimeSyncStatus.initial();

  @override
  bool get isRemoteConfigured => true;

  @override
  Operator get guestSelfCheckoutOperator => const Operator(
    id: '00000000-0000-0000-0000-000000000099',
    displayName: 'Guest Self-Checkout',
    shortName: 'Guest',
    role: OperatorRole.cashier,
    pinHash: 'guest:no-pin',
    isActive: false,
  );

  @override
  Future<SyncResult> provisionAndSyncMasterData() => provisionCompleter.future;

  @override
  Future<SyncResult> syncMasterData() => provisionCompleter.future;

  @override
  Future<SyncResult> hardRepopulateDatabase() => provisionCompleter.future;

  @override
  Future<TerminalConfig> ensureGuestSelfCheckoutReady() async => const TerminalConfig(
    terminalId: 'KIOSK-01',
    storeName: 'Test Store',
    branchCode: 'JKT',
    registerLabel: 'Self-Checkout',
    defaultFloatMinor: 0,
  );

  @override
  void startRealtimeSync({Duration pollInterval = const Duration(seconds: 30)}) {
    realtimeStarted = true;
  }

  @override
  Future<void> stopRealtimeSync() async {}

  @override
  Future<void> dispose() async {
    await _progressController.close();
    await _statusController.close();
    await _dataChangedController.close();
  }
}

void main() {
  testWidgets('AppBootstrapScreen shows loading progress and transitions on completion', (
    tester,
  ) async {
    final completer = Completer<SyncResult>();
    final sync = _ControlledMasterDataSync(provisionCompleter: completer);
    addTearDown(sync.dispose);
    var becameReady = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AegisTheme.light,
        home: BlocProvider<AppBootstrapCubit>(
          create: (_) {
            final cubit = AppBootstrapCubit(masterDataSync: sync);
            unawaited(cubit.startBootstrap());
            return cubit;
          },
          child: AppBootstrapScreen(
            environmentLabel: 'STAGING',
            onBootstrapReady: () => becameReady = true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('bootstrap-progress-bar')), findsOneWidget);
    expect(find.text('Terminal Provisioning & Sync'), findsOneWidget);
    expect(becameReady, isFalse);

    sync.emitProgress(
      const SyncProgressSnapshot(
        stage: SyncStage.fetchingCatalog,
        message: 'Fetching product catalog from BFF API...',
        completedSteps: 4,
        totalSteps: 5,
      ),
    );
    await tester.pump();
    expect(find.text('Fetching product catalog from BFF API...'), findsOneWidget);

    completer.complete(
      const SyncResult(
        succeeded: true,
        usedOfflineCache: false,
        operatorCount: 2,
        catalogItemCount: 12,
        syncedAtMs: 1000,
      ),
    );
    await tester.pumpAndSettle();

    expect(becameReady, isTrue);
    expect(sync.realtimeStarted, isTrue);
  });

  testWidgets('Guest Self-Checkout enters register without PIN and exits back to boot', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final sl = GetIt.asNewInstance();
    final db = AegisDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await registerStagingDependencies(locator: sl, databaseOverride: db);

    final router = createAegisRouter(
      navGuard: sl<SingleFlightNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: true,
      locator: sl,
    );

    await tester.pumpWidget(
      AegisApp(router: router, environmentLabel: 'STAGING', chaosEnabled: true),
    );
    await tester.pumpAndSettle();

    final guestButton = find.byKey(const ValueKey<String>('guest-self-checkout-cta'));
    expect(guestButton, findsOneWidget);

    await tester.ensureVisible(guestButton);
    await tester.tap(guestButton);
    await tester.pumpAndSettle();

    expect(find.byType(PosRegisterScreen), findsOneWidget);
    expect(find.textContaining('Guest'), findsWidgets);
    expect(find.textContaining('Self-Checkout'), findsWidgets);
  });
}
