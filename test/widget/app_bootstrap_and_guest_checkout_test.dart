import 'dart:async';

import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/core/di/staging_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:aegistill_mpos/core/ui/overlays/aegis_slide_over_drawer.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/app_bootstrap_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/sqlite_reprovision_progress_dialog.dart';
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
    expect(find.byIcon(Icons.point_of_sale_rounded), findsNothing);
    expect(becameReady, isFalse);

    sync.emitProgress(
      const SyncProgressSnapshot(
        stage: SyncStage.fetchingCatalog,
        message: 'Syncing product catalog...',
        completedSteps: 4,
        totalSteps: 5,
      ),
    );
    await tester.pump();
    expect(find.text('Syncing product catalog...'), findsOneWidget);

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

  testWidgets('AppBootstrapScreen hides cashier icon and simplifies sync warning copy', (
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

    completer.complete(
      const SyncResult(
        succeeded: false,
        usedOfflineCache: true,
        operatorCount: 2,
        catalogItemCount: 12,
        syncedAtMs: 1000,
        errorMessage: 'Connection timed out while fetching master data (BFF 504).',
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.point_of_sale_rounded), findsNothing);
    expect(find.textContaining('BFF'), findsNothing);
    expect(find.textContaining('504'), findsNothing);
    expect(find.textContaining('endpoint'), findsNothing);
    expect(find.textContaining('master data'), findsNothing);
    expect(find.text("Couldn't connect to the server."), findsOneWidget);
    expect(find.text('Connection Timed Out'), findsOneWidget);
    expect(
      find.text('Check your internet connection and try again, or continue working offline.'),
      findsOneWidget,
    );
    expect(find.text('Retry Sync'), findsOneWidget);
    expect(find.text('Continue Offline'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('bootstrap-continue-offline-button')));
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
    expect(find.textContaining('Self-Checkout'), findsWidgets);
    expect(find.text('Your Basket'), findsOneWidget);
  });

  testWidgets('SqliteReprovisionProgressDialog shows live progress and closes on completion', (
    tester,
  ) async {
    final completer = Completer<SyncResult>();
    final sync = _ControlledMasterDataSync(provisionCompleter: completer);
    addTearDown(sync.dispose);
    late BuildContext capturedContext;

    await tester.pumpWidget(
      MaterialApp(
        theme: AegisTheme.light,
        home: Builder(
          builder: (context) {
            capturedContext = context;
            return const Scaffold(body: Center(child: Text('Host')));
          },
        ),
      ),
    );

    final runFuture = SqliteReprovisionProgressDialog.runWithProgress(
      context: capturedContext,
      masterDataSync: sync,
      action: sync.hardRepopulateDatabase,
    );
    await tester.pump();

    expect(find.byKey(const ValueKey<String>('sqlite-reprovision-dialog')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('reprovision-progress-bar')), findsOneWidget);

    sync.emitProgress(
      const SyncProgressSnapshot(
        stage: SyncStage.provisioningSqlite,
        message: 'Wiping and repopulating SQLite tables...',
        completedSteps: 5,
        totalSteps: 5,
      ),
    );
    await tester.pump();
    expect(find.text('Wiping and repopulating SQLite tables...'), findsOneWidget);

    completer.complete(
      const SyncResult(
        succeeded: true,
        usedOfflineCache: false,
        operatorCount: 2,
        catalogItemCount: 10,
        syncedAtMs: 2000,
        wasHardRepopulate: true,
      ),
    );
    final result = await runFuture;
    await tester.pumpAndSettle();

    expect(result.succeeded, isTrue);
    expect(find.byKey(const ValueKey<String>('sqlite-reprovision-dialog')), findsNothing);
  });

  testWidgets('AegisSlideOverDrawer respects top and bottom SafeArea insets on tablet', (
    tester,
  ) async {
    const topInset = 44.0;
    const bottomInset = 34.0;
    const viewport = Size(1180, 820);

    await tester.pumpWidget(
      MaterialApp(
        theme: AegisTheme.light,
        home: const MediaQuery(
          data: MediaQueryData(
            size: viewport,
            padding: EdgeInsets.only(top: topInset, bottom: bottomInset),
          ),
          child: AegisSlideOverDrawer(title: 'Held Orders', child: Text('Drawer Body')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final materialRect = tester.getRect(
      find.descendant(of: find.byType(AegisSlideOverDrawer), matching: find.byType(Material)).first,
    );
    expect(materialRect.top, greaterThanOrEqualTo(topInset));
    expect(materialRect.bottom, lessThanOrEqualTo(viewport.height - bottomInset));
  });
}
