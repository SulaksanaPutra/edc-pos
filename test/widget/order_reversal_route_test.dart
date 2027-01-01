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
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/supervisor_console/application/shift_sales.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/ports/order_reversal_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _Unused extends Fake implements PaymentGatewayPort {}

void main() {
  Future<({PosDatabase db, WalDao wal, AppRouteCoordinator coordinator})> openHistory(
    WidgetTester tester,
  ) async {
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
    final sl = GetIt.asNewInstance()
      ..registerSingleton<WalRepositoryPort>(wal)
      ..registerSingleton<OrderReversalPort>(OrderReversalDao(db))
      ..registerSingleton<PinAttemptLog>(PinAttemptLog())
      ..registerSingleton<DualClock>(clock)
      ..registerSingleton<PaymentGatewayPort>(_Unused());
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
    await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-historyReversals')));
    await tester.pumpAndSettle();
    return (db: db, wal: wal, coordinator: coordinator);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final target = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> approve(WidgetTester tester) async {
    await tapKey(tester, 'reason-chip-${StructuredReasonCode.customerCancellation.wireValue}');
    await tapKey(tester, 'supervisor-continue-pin-btn');
    for (final digit in '123456'.split('')) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey<String>('supervisor-authorize-btn')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<String> orderPaidWith(PosDatabase db, TenderType tender) async =>
      (await db.select(db.paymentLegs).get())
          .singleWhere((leg) => leg.tenderType == tender)
          .orderId;

  testWidgets('voiding a card sale needs a supervisor and the terminal reference', (tester) async {
    final h = await openHistory(tester);
    final orderId = await orderPaidWith(h.db, TenderType.edcCard);
    await tapKey(tester, 'history-row-$orderId');
    expect(find.text('Void Transaction'), findsOneWidget);
    await tapKey(tester, 'drawer-reversal-cta');
    expect(find.text('Approve Void'), findsOneWidget);
    await approve(tester);

    await tapKey(tester, 'reversal-card-confirm-btn');
    expect(find.text('Enter the reference number from the terminal slip.'), findsOneWidget);
    expect((await h.wal.getOrderById(orderId))?.status, OrderStatus.paid);

    await tester.enterText(
      find.byKey(const ValueKey<String>('reversal-card-reference-input')),
      'RRN-77',
    );
    await tester.pump(const Duration(seconds: 1));
    await tapKey(tester, 'reversal-card-confirm-btn');
    expect(find.text('Sale Voided'), findsOneWidget);
    await tapKey(tester, 'reversal-done-btn');

    expect((await h.wal.getOrderById(orderId))?.status, OrderStatus.voided);
    expect(find.textContaining('Voided'), findsWidgets);
    final saved = await OrderReversalDao(h.db).getRefundsForOrder(orderId);
    expect(saved.single.gatewayRefundRef, 'RRN-77');
    expect(saved.single.authorizedBySupervisorId, 'op-sup');

    await tapKey(tester, 'history-row-$orderId');
    await tester.tap(find.byKey(const ValueKey<String>('drawer-reversal-cta')));
    await tester.pumpAndSettle();
    expect(find.text('Approve Void'), findsNothing);
  });

  testWidgets('a past sale is found by search and refunded in cash', (tester) async {
    final h = await openHistory(tester);
    final orderId = await orderPaidWith(h.db, TenderType.cash);
    final shift = (await h.wal.getActiveShift())!;
    await h.wal.settleShift(
      shift: shift.copyWith(
        batchStatus: BatchStatus.settled,
        status: ShiftStatus.closed,
        closedAtServerMs: shift.openedAtServerMs,
      ),
      reconciliation: EodReconciliation(
        id: 'eod-1',
        shiftId: shift.id,
        batchNumber: 1,
        cardWalTotalMinor: zeroIdr,
        cardEdcTotalMinor: zeroIdr,
        cardAcquirerTotalMinor: zeroIdr,
        cardVarianceMinor: zeroIdr,
        qrisWalletWalTotalMinor: zeroIdr,
        qrisWalletAcquirerTotalMinor: zeroIdr,
        qrisWalletVarianceMinor: zeroIdr,
        expectedCashMinor: zeroIdr,
        countedCashMinor: zeroIdr,
        cashVarianceMinor: zeroIdr,
        auditPackHash: 'hash',
        closedAtServerMs: shift.openedAtServerMs,
      ),
    );
    h.coordinator.restoreShiftSales(
      const ShiftSales(totalMinor: 0, history: <TransactionHistoryEntry>[]),
    );
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey<String>('history-search-field')),
        matching: find.byType(EditableText),
      ),
      orderId,
    );
    await tester.pumpAndSettle();
    await tapKey(tester, 'history-row-$orderId');
    await tapKey(tester, 'drawer-reversal-cta');
    expect(find.text('Approve Refund'), findsOneWidget);
    await approve(tester);

    expect(find.text('Refund Complete'), findsOneWidget);
    expect(find.text('Hand back in cash'), findsOneWidget);
    await tapKey(tester, 'reversal-done-btn');
    final order = await h.wal.getOrderById(orderId);
    expect(order?.refundableRemainingMinor, zeroIdr);
    final entries = await h.wal.getLedgerEntriesForOrder(orderId);
    expect(LedgerJournalEngine.verifyLedger(entries, currency: idr).errors, isEmpty);
  });
}
