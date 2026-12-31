import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/boot_route_host.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _Attestation extends Fake implements AttestationPort {
  bool isTrusted = true;

  @override
  Future<AttestationResult> verifyIntegrity() async => AttestationResult(
    isDeviceTrusted: isTrusted,
    isSimBound: true,
    serverEpochMs: 1735000000000,
    deviceClockDriftMs: 0,
  );
}

final class _PaidGateway extends Fake implements PaymentGatewayPort {
  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async => const GatewayPaymentResult(state: PaymentLegState.paid, serverEventSeq: 1);
}

Operator _operator(String id, OperatorRole role, String pin) => Operator(
  id: id,
  displayName: id,
  shortName: id,
  role: role,
  pinHash: Sha256Hasher.digestHex('$id:$pin'),
);

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late PosDatabase db;
  late WalDao wal;
  late FakeDualClock clock;
  late _Attestation attestation;
  late AppRouteCoordinator coordinator;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    clock = FakeDualClock();
    attestation = _Attestation();
    await seedStore(db);
    await wal.insertOperatorIfAbsent(_operator('op-owner', OperatorRole.staff, '123456'));
    await wal.insertOperatorIfAbsent(_operator('op-other', OperatorRole.staff, '222222'));
    await wal.insertOperatorIfAbsent(_operator('op-sup', OperatorRole.supervisor, '654321'));
    final shift = ShiftSession(
      id: 'shift-open',
      terminalId: idrTerminalConfig.terminalId,
      batchNumber: 7,
      batchStatus: BatchStatus.open,
      ownerOperatorId: 'op-owner',
      activeOperatorId: 'op-owner',
      openingFloatMinor: const Money(50000, idr),
      status: ShiftStatus.open,
      openedAtServerMs: clock.serverSyncedMs - 3600000,
      openedAtMonotonicMs: clock.monotonicMs,
    );
    await wal.saveShiftSession(shift);
    final beforeCrash = AppRouteCoordinator(
      sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig),
    )..activeShift = shift;
    await beforeCrash.recordAndPersistPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 48000,
      tenderType: TenderType.cash,
      cashTenderedMinor: 50000,
    );
    clock.advanceMs(1000);
    await beforeCrash.recordAndPersistPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 20000,
      tenderType: TenderType.edcCard,
      approvalCode: 'APPR-9',
      rrn: 'RRN-9',
      maskedPan: '**** 1234',
    );
    beforeCrash.dispose();
    coordinator = AppRouteCoordinator();
  });

  tearDown(() async {
    coordinator.dispose();
    await db.close();
  });

  Future<void> restartApp(WidgetTester tester) async {
    tester.view
      ..physicalSize = const Size(1180, 820)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final locator = GetIt.asNewInstance()
      ..registerSingleton<WalRepositoryPort>(wal)
      ..registerSingleton<AttestationPort>(attestation)
      ..registerSingleton<PaymentGatewayPort>(_PaidGateway())
      ..registerSingleton<PinAttemptLog>(PinAttemptLog())
      ..registerSingleton<DualClock>(clock);
    final router = GoRouter(
      initialLocation: Routes.boot,
      routes: <RouteBase>[
        GoRoute(
          path: Routes.boot,
          builder: (_, _) => BootRouteHost(locator: locator, coordinator: coordinator),
        ),
        GoRoute(
          path: Routes.register,
          builder: (_, _) => const Scaffold(body: Text('register-open')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: router),
    );
    await _settle(tester);
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    final finder = find.byKey(ValueKey<String>(key)).last;
    await tester.ensureVisible(finder);
    await tester.tap(finder);
    await _settle(tester);
  }

  Future<void> enterPin(WidgetTester tester, String modeKey, String pin) async {
    await tapKey(tester, modeKey);
    for (final digit in pin.split('')) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')).last);
      await tester.pump();
    }
    await tapKey(tester, 'terminal-unlock-submit');
  }

  Future<void> closeApp(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await _settle(tester);
  }

  testWidgets('the shift owner continues the same shift with its sales intact', (tester) async {
    await restartApp(tester);
    expect(find.text('op-owner'), findsWidgets);
    await enterPin(tester, 'lock-mode-owner', '123456');

    expect(find.text('register-open'), findsOneWidget);
    final shift = await wal.getActiveShift();
    expect(shift?.id, 'shift-open');
    expect(shift?.status, ShiftStatus.open);
    expect(coordinator.activeShift?.id, 'shift-open');
    expect(coordinator.activeOperator?.id, 'op-owner');
    expect(coordinator.terminalConfig, isNotNull);
    expect(coordinator.totalSalesMinor, 68000);
    expect(coordinator.recordedHistory.map((entry) => entry.amountMinor), <int>[20000, 48000]);
    expect(coordinator.recordedHistory.first.paymentMethod, PaymentMethodKind.edcCard);
    expect(coordinator.recordedHistory.first.rrn, 'RRN-9');
    expect(coordinator.recordedHistory.first.authCode, 'APPR-9');
    final openedMs = coordinator.activeShift?.openedAtMonotonicMs ?? 0;
    expect(clock.monotonicMs - openedMs, 3601000);
    await closeApp(tester);
  });

  testWidgets('a payment recovered after a crash counts in the continued shift', (tester) async {
    final beforeCrash = AppRouteCoordinator(
      sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig),
    )..activeShift = await wal.getActiveShift();
    final payment = await beforeCrash.buildPendingPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 32000,
      tenderType: TenderType.qris,
      idempotencyKey: 'key-crash',
    );
    beforeCrash.dispose();
    await wal.commitOrderAndLegs(
      order: payment.order,
      lineItems: payment.lineItems,
      legs: [payment.leg],
    );

    await restartApp(tester);
    expect(find.text('Terminal Locked'), findsNothing);
    await tapKey(tester, 'boot-recovery-retry-btn');
    await tapKey(tester, 'boot-recovery-acknowledge-btn');
    await enterPin(tester, 'lock-mode-owner', '123456');

    expect(find.text('register-open'), findsOneWidget);
    expect(coordinator.totalSalesMinor, 100000);
    expect(coordinator.recordedHistory, hasLength(3));
    await closeApp(tester);
  });

  testWidgets('a split payment cut off by a crash does not block the shift', (tester) async {
    final beforeCrash = AppRouteCoordinator(
      sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig),
    )..activeShift = await wal.getActiveShift();
    final payment = await beforeCrash.buildPendingPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 32000,
      tenderType: TenderType.cash,
      idempotencyKey: 'key-cash',
    );
    beforeCrash.dispose();
    const half = Money(16000, idr);
    await wal.commitOrderAndLegs(
      order: payment.order,
      lineItems: payment.lineItems,
      legs: [
        payment.leg.copyWith(
          amountMinor: half,
          fsmState: PaymentLegState.paid,
          fsmRank: PaymentLegState.paid.rank,
        ),
        payment.leg.copyWith(
          id: 'leg-second',
          legIndex: 2,
          idempotencyKey: 'key-card',
          tenderType: TenderType.edcCard,
          amountMinor: half,
          fsmState: PaymentLegState.initiated,
          fsmRank: PaymentLegState.initiated.rank,
        ),
      ],
    );

    await restartApp(tester);
    await enterPin(tester, 'lock-mode-owner', '123456');

    expect(find.text('register-open'), findsOneWidget);
    expect(coordinator.totalSalesMinor, 68000);
    expect(await wal.getUnresolvedLegs(), isEmpty);
    expect((await wal.getOpenExceptions()).single.amountMinor, half);
    await closeApp(tester);
  });

  testWidgets('a supervisor can take over the shift', (tester) async {
    await restartApp(tester);
    await enterPin(tester, 'lock-mode-supervisor', '654321');

    expect(find.text('register-open'), findsOneWidget);
    expect(coordinator.activeOperator?.id, 'op-sup');
    expect((await wal.getActiveShift())?.ownerOperatorId, 'op-owner');
    expect((await wal.getActiveShift())?.activeOperatorId, 'op-sup');
    expect(coordinator.totalSalesMinor, 68000);
    await closeApp(tester);
  });

  testWidgets('another cashier cannot continue the shift', (tester) async {
    await restartApp(tester);
    await enterPin(tester, 'lock-mode-owner', '222222');

    expect(find.text('register-open'), findsNothing);
    expect((await wal.getActiveShift())?.status, ShiftStatus.locked);
    await closeApp(tester);
  });

  testWidgets('a device that fails its security check cannot continue the shift', (tester) async {
    attestation.isTrusted = false;
    await restartApp(tester);

    expect(find.byKey(const ValueKey<String>('fatal-attestation-banner')), findsOneWidget);
    expect(find.text('Terminal Locked'), findsNothing);
    await closeApp(tester);
  });
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
