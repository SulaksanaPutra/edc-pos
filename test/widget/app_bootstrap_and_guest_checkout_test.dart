import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/ui/overlays/pos_slide_over_drawer.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_bloc.dart';
import 'package:pos/features/boot_shift/presentation/screens/app_bootstrap_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/sqlite_reprovision_progress_dialog.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/default/default_module.dart';

import '../unit/support/store_money_fixtures.dart';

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
    role: OperatorRole.guest,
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
    moneySettings: idrStoreMoney,
    terminalId: 'KIOSK-01',
    storeName: 'Test Store',
    branchCode: 'JKT',
    registerLabel: 'Self-Checkout',
    defaultFloatMinor: zeroIdr,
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
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BlocProvider<AppBootstrapBloc>(
          create: (_) => AppBootstrapBloc(masterDataSync: sync)..add(const AppBootstrapStarted()),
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
    expect(find.byIcon(LucideIcons.store), findsNothing);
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
    expect(find.text('Loading product catalog...'), findsOneWidget);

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
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BlocProvider<AppBootstrapBloc>(
          create: (_) => AppBootstrapBloc(masterDataSync: sync)..add(const AppBootstrapStarted()),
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

    expect(find.byIcon(LucideIcons.store), findsNothing);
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
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedStore(db);
    await registerStagingDependencies(
      tenant: DefaultModule.instance,
      locator: sl,
      databaseOverride: db,
    );

    final router = createPosRouter(
      navGuard: sl<PaymentNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: true,
      locator: sl,
    );

    await tester.pumpWidget(
      PosApp(
        router: router,
        environmentLabel: 'STAGING',
        chaosEnabled: true,
        sessionContext: sl<SessionContext>(),
        masterDataSync: sl<MasterDataSyncPort>(),
      ),
    );
    await tester.pumpAndSettle();

    final guestButton = find.byKey(const ValueKey<String>('guest-self-checkout-cta'));
    expect(guestButton, findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);
    expect(
      find.descendant(of: guestButton, matching: find.byIcon(LucideIcons.shoppingBag)),
      findsNothing,
    );

    await tester.ensureVisible(guestButton);
    await tester.tap(guestButton);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.textContaining('Test Store'), findsWidgets);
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
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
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
    expect(find.text('Saving data to this terminal...'), findsOneWidget);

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

  testWidgets('PosSlideOverDrawer respects top and bottom SafeArea insets on tablet', (
    tester,
  ) async {
    const topInset = 44.0;
    const bottomInset = 34.0;
    const viewport = Size(1180, 820);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: const MediaQuery(
          data: MediaQueryData(
            size: viewport,
            padding: EdgeInsets.only(top: topInset, bottom: bottomInset),
          ),
          child: PosSlideOverDrawer(title: 'Held Orders', child: Text('Drawer Body')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final materialRect = tester.getRect(
      find.descendant(of: find.byType(PosSlideOverDrawer), matching: find.byType(Material)).first,
    );
    expect(materialRect.top, greaterThanOrEqualTo(topInset));
    expect(materialRect.bottom, lessThanOrEqualTo(viewport.height - bottomInset));
  });
}
