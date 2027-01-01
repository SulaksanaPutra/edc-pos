import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/order_reversal_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/supervisor_route_host.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _Terminal extends Fake implements EdcDriverPort {
  _Terminal(this.totalMinor);

  final int? totalMinor;

  @override
  Future<EdcBatchTotals> queryBatchTotals() async {
    final total = totalMinor;
    if (total == null) {
      throw Exception('terminal offline');
    }
    return EdcBatchTotals(batchId: 'B-1', transactionCount: 1, totalMinor: Money(total, idr));
  }
}

final class _Bank extends Fake implements PaymentGatewayPort {
  @override
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId) async =>
      AcquirerClearingSummary(
        batchId: batchId,
        cardTotalMinor: const Money(30000, idr),
        qrisWalletTotalMinor: zeroIdr,
      );

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async => const GatewayPaymentResult(state: PaymentLegState.expired, serverEventSeq: 5);
}

void main() {
  Future<({PosDatabase db, WalDao wal})> openEndOfDay(
    WidgetTester tester, {
    int? terminalTotalMinor = 30000,
    bool hasUnfinishedPayment = false,
  }) async {
    tester.view
      ..physicalSize = const Size(1180, 1000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final supervisor = Operator(
      id: 'op-sup',
      displayName: 'Supervisor',
      shortName: 'Super',
      role: OperatorRole.supervisor,
      pinHash: Sha256Hasher.digestHex('op-sup:123456'),
    );
    await seedStore(db, operators: <Operator>[supervisor]);
    final wal = WalDao(db);
    final clock = FakeDualClock();
    final shift = ShiftSession(
      id: 'shift-1',
      terminalId: idrTerminalConfig.terminalId,
      batchNumber: 1,
      batchStatus: BatchStatus.open,
      ownerOperatorId: supervisor.id,
      activeOperatorId: supervisor.id,
      openingFloatMinor: const Money(1000000, idr),
      status: ShiftStatus.open,
      openedAtServerMs: clock.serverSyncedMs,
      openedAtMonotonicMs: 0,
    );
    await wal.saveShiftSession(shift);
    final coordinator =
        AppRouteCoordinator(sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig))
          ..activeOperator = supervisor
          ..activeShift = shift;
    for (final (tender, amountMinor) in <(TenderType, int)>[
      (TenderType.cash, 48000),
      (TenderType.edcCard, 30000),
    ]) {
      await coordinator.recordAndPersistPayment(
        walRepository: wal,
        clock: clock,
        amountMinor: amountMinor,
        tenderType: tender,
      );
    }
    if (hasUnfinishedPayment) {
      final pending = await coordinator.buildPendingPayment(
        walRepository: wal,
        clock: clock,
        amountMinor: 70000,
        tenderType: TenderType.qris,
        idempotencyKey: 'key-pending',
      );
      await wal.commitOrderAndLegs(
        order: pending.order,
        lineItems: pending.lineItems,
        legs: <PaymentLeg>[pending.leg],
      );
    }
    final sl = GetIt.asNewInstance()
      ..registerSingleton<WalRepositoryPort>(wal)
      ..registerSingleton<OrderReversalPort>(OrderReversalDao(db))
      ..registerSingleton<PinAttemptLog>(PinAttemptLog())
      ..registerSingleton<DualClock>(clock)
      ..registerSingleton<EdcDriverPort>(_Terminal(terminalTotalMinor))
      ..registerSingleton<PaymentGatewayPort>(_Bank());
    final router = GoRouter(
      initialLocation: Routes.supervisor,
      routes: <RouteBase>[
        GoRoute(
          path: Routes.supervisor,
          builder: (_, _) => SupervisorRouteHost(locator: sl, coordinator: coordinator),
        ),
        GoRoute(
          path: Routes.boot,
          builder: (_, _) => const Scaffold(body: Text('START SCREEN')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-endOfDay')));
    await tester.pumpAndSettle();
    return (db: db, wal: wal);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> countCash(WidgetTester tester, String digits) async {
    await tapKey(tester, 'eod-count-cash-btn');
    for (final digit in digits.split('')) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')));
      await tester.pump();
    }
    await tapKey(tester, 'eod-counted-cash-apply');
  }

  testWidgets('closes the batch when the drawer, terminal, and bank all match', (tester) async {
    final h = await openEndOfDay(tester);
    expect(find.text('Rp 1.048.000'), findsOneWidget);
    await tapKey(tester, 'eod-settle-batch-btn');
    expect(find.text('START SCREEN'), findsNothing);

    await countCash(tester, '1048000');
    expect(find.text('Totals Match'), findsOneWidget);
    await tapKey(tester, 'eod-settle-batch-btn');

    expect(find.text('START SCREEN'), findsOneWidget);
    expect(await h.wal.getActiveShift(), isNull);
    final saved = await h.wal.getLatestEodReconciliation();
    expect(saved?.cardWalTotalMinor, const Money(30000, idr));
    expect(saved?.expectedCashMinor, const Money(1048000, idr));
    expect(saved?.cashVarianceMinor, zeroIdr);
    expect(saved?.overrideReasonCode, isNull);
  });

  testWidgets('missing cash needs a supervisor PIN and is recorded', (tester) async {
    final h = await openEndOfDay(tester);
    await countCash(tester, '1000000');
    expect(find.text('Totals Do Not Match'), findsOneWidget);
    await tapKey(tester, 'eod-settle-batch-btn');
    expect(find.text('START SCREEN'), findsNothing);
    expect(await h.wal.getActiveShift(), isNotNull);

    final continueToPin = find.byKey(const ValueKey<String>('supervisor-continue-pin-btn'));
    if (continueToPin.evaluate().isNotEmpty) {
      await tapKey(tester, 'supervisor-continue-pin-btn');
    }
    for (final digit in '123456'.split('')) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')));
      await tester.pump();
    }
    await tapKey(tester, 'supervisor-authorize-btn');

    expect(find.text('START SCREEN'), findsOneWidget);
    final saved = await h.wal.getLatestEodReconciliation();
    expect(saved?.cashVarianceMinor, const Money(-48000, idr));
    expect(saved?.overrideReasonCode, StructuredReasonCode.eodVarianceApproved);
    expect(saved?.approvedBySupervisorId, 'op-sup');
  });

  testWidgets('never says totals match when the card terminal is offline', (tester) async {
    await openEndOfDay(tester, terminalTotalMinor: null);
    await countCash(tester, '1048000');
    expect(find.text('Totals Match'), findsNothing);
    expect(find.text('Some Totals Could Not Be Checked'), findsOneWidget);
    expect(find.text('Not Available'), findsWidgets);
  });

  testWidgets('a different terminal total is reported', (tester) async {
    await openEndOfDay(tester, terminalTotalMinor: 20000);
    await countCash(tester, '1048000');
    expect(find.text('Totals Do Not Match'), findsOneWidget);
  });

  testWidgets('a payment with no known result must be checked before closing', (tester) async {
    final h = await openEndOfDay(tester, hasUnfinishedPayment: true);
    await countCash(tester, '1048000');
    expect(find.text('Batch Cannot Be Closed Yet'), findsOneWidget);
    await tapKey(tester, 'eod-settle-batch-btn');
    expect(await h.wal.getActiveShift(), isNotNull);

    Future<void> tapAndSettle(String key) async {
      await tester.tap(find.byKey(ValueKey<String>(key)));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tapAndSettle('eod-check-payments-btn');
    await tapAndSettle('boot-recovery-retry-btn');
    await tapAndSettle('boot-recovery-acknowledge-btn');
    expect(await h.wal.getUnresolvedLegs(), isEmpty);
    expect(find.text('Totals Match'), findsOneWidget);
    await tapKey(tester, 'eod-settle-batch-btn');
    expect(find.text('START SCREEN'), findsOneWidget);
  });
}
