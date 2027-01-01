import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/order_reversal_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/boot_route_host.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_bloc.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _TrustedAttestation extends Fake implements AttestationPort {
  @override
  Future<AttestationResult> verifyIntegrity() async => const AttestationResult(
    isDeviceTrusted: true,
    isSimBound: true,
    serverEpochMs: 1735000000000,
    deviceClockDriftMs: 0,
  );
}

final class _StatusGateway extends Fake implements PaymentGatewayPort {
  GatewayPaymentResult result = const GatewayPaymentResult(
    state: PaymentLegState.unknownTimeout,
    serverEventSeq: 0,
  );

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async => result;
}

const Operator _supervisor = Operator(
  id: 'op-sup-01',
  displayName: 'Made Wijaya',
  shortName: 'Made W.',
  role: OperatorRole.supervisor,
  pinHash: '',
);

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late PosDatabase db;
  late WalDao wal;
  late FakeDualClock clock;
  late _StatusGateway gateway;
  late GetIt locator;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    clock = FakeDualClock();
    gateway = _StatusGateway();
    await seedStore(db);
    await wal.insertOperatorIfAbsent(
      _supervisor.copyWith(pinHash: Sha256Hasher.digestHex('op-sup-01:654321')),
    );
    final shift = ShiftSession(
      id: 'shift-old',
      terminalId: idrTerminalConfig.terminalId,
      batchNumber: 1,
      batchStatus: BatchStatus.open,
      ownerOperatorId: _supervisor.id,
      activeOperatorId: _supervisor.id,
      openingFloatMinor: const Money(0, idr),
      status: ShiftStatus.open,
      openedAtServerMs: clock.serverSyncedMs,
      openedAtMonotonicMs: clock.monotonicMs,
    );
    await wal.saveShiftSession(shift);
    final beforeCrash = AppRouteCoordinator(
      sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig),
    )..activeShift = shift;
    final payment = await beforeCrash.buildPendingPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 48000,
      tenderType: TenderType.edcCard,
      idempotencyKey: 'key-1',
    );
    await wal.commitOrderAndLegs(
      order: payment.order,
      lineItems: payment.lineItems,
      legs: [payment.leg],
    );
    await wal.saveShiftSession(shift.copyWith(status: ShiftStatus.closed, closedAtServerMs: 1));
    beforeCrash.dispose();
    locator = GetIt.asNewInstance()
      ..registerSingleton<WalRepositoryPort>(wal)
      ..registerSingleton<AttestationPort>(_TrustedAttestation())
      ..registerSingleton<PaymentGatewayPort>(gateway)
      ..registerSingleton<PinAttemptLog>(PinAttemptLog())
      ..registerSingleton<DualClock>(clock);
  });

  tearDown(() => db.close());

  Future<void> restartApp(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1180, 820)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final coordinator = AppRouteCoordinator();
    addTearDown(coordinator.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BootRouteHost(locator: locator, coordinator: coordinator),
      ),
    );
    await _settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey<String>(key));
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await _settle(tester);
  }

  testWidgets('a payment charged before a crash is completed after the restart', (tester) async {
    await restartApp(tester);
    expect(find.text('Unresolved Payment Found'), findsOneWidget);

    await tapKey(tester, 'boot-recovery-retry-btn');
    expect((await wal.getUnresolvedLegs()).single.fsmState, PaymentLegState.inFlight);

    gateway.result = const GatewayPaymentResult(
      state: PaymentLegState.paid,
      serverEventSeq: 1,
      approvalCode: 'APPR-1',
    );
    await tapKey(tester, 'boot-recovery-retry-btn');
    final order = await db.select(db.orders).getSingle();
    expect(order.status, OrderStatus.paid);
    expect((await wal.getLegsForOrder(order.id)).single.approvalCode, 'APPR-1');
    expect(await wal.getLedgerEntriesForOrder(order.id), hasLength(2));

    await tapKey(tester, 'boot-recovery-acknowledge-btn');
    expect(find.text('Unresolved Payment Found'), findsNothing);
    expect(await wal.getUnresolvedLegs(), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await _settle(tester);
  });

  testWidgets('a supervisor can set an unknown payment aside so a shift can open', (tester) async {
    await restartApp(tester);
    clock.advanceMs(15000);
    await tester.pump(const Duration(seconds: 1));
    await _settle(tester);
    await tapKey(tester, 'boot-recovery-bypass-btn');
    await tapKey(tester, 'supervisor-continue-pin-btn');
    for (final digit in '654321'.split('')) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')).last);
      await tester.pump();
    }
    await _settle(tester);
    final authorize = find.byKey(const ValueKey<String>('supervisor-authorize-btn'));
    if (authorize.evaluate().isNotEmpty) {
      await tapKey(tester, 'supervisor-authorize-btn');
    }

    final review = (await wal.getOpenExceptions()).single;
    expect(review.amountMinor, const Money(48000, idr));
    expect(await wal.getUnresolvedLegs(), isEmpty);
    await tapKey(tester, 'boot-recovery-acknowledge-btn');
    expect(find.text('Unresolved Payment Found'), findsNothing);

    final console = SupervisorConsoleBloc(walRepository: wal, reversals: OrderReversalDao(db))
      ..add(const SupervisorConsoleExceptionsLoadRequested());
    addTearDown(console.close);
    await _settle(tester);
    expect(console.state.exceptions.single.isUnresolvedPayment, isTrue);
    console.add(
      SupervisorConsoleExceptionResolved(
        exceptionId: review.id,
        supervisorId: _supervisor.id,
        resolvedAtServerMs: 1735000000000,
        isRefunded: false,
      ),
    );
    await _settle(tester);
    expect(console.state.exceptions, isEmpty);
    expect((await db.select(db.exceptionEvents).getSingle()).status, ExceptionStatus.resolved);
    await tester.pumpWidget(const SizedBox.shrink());
    await _settle(tester);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
