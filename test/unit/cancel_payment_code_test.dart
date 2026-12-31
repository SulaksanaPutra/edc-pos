import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/boot_recovery_phase.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/payment_execution/application/qris_cancel_status.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_bloc.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

final class _Bank extends Fake implements PaymentGatewayPort {
  final Map<String, PaymentLegState> codes = <String, PaymentLegState>{};
  final List<String> cancelled = <String>[];
  Completer<void>? codeDelay;
  Completer<void>? checkDelay;
  bool isCancelReachable = true;

  GatewayPaymentResult _result(String? id) => GatewayPaymentResult(
    state: codes[id] ?? PaymentLegState.unknownTimeout,
    serverEventSeq: codes.containsKey(id) ? 5 : 0,
    gatewayIntentId: id,
    qrPayload: 'QR-$id',
    vaNumber: 'VA-$id',
  );

  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) async {
    final id = 'code-${codes.length + 1}';
    codes[id] = PaymentLegState.inFlight;
    await codeDelay?.future;
    return _result(id);
  }

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async {
    final result = _result(gatewayIntentId);
    await checkDelay?.future;
    return result;
  }

  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) async {
    if (!isCancelReachable) {
      return const GatewayPaymentResult(state: PaymentLegState.unknownTimeout, serverEventSeq: 0);
    }
    if (codes[gatewayIntentId] == PaymentLegState.paid) {
      return const GatewayPaymentResult(state: PaymentLegState.failed, serverEventSeq: 0);
    }
    cancelled.add(gatewayIntentId);
    codes[gatewayIntentId] = PaymentLegState.reversed;
    return _result(gatewayIntentId);
  }
}

void main() {
  late PosDatabase db;
  late WalDao wal;
  late FakeDualClock clock;
  late _Bank bank;
  late AppRouteCoordinator coordinator;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    wal = WalDao(db);
    clock = FakeDualClock();
    bank = _Bank();
    const cashier = Operator(
      id: 'op-1',
      displayName: 'Cashier',
      shortName: 'Cashier',
      role: OperatorRole.staff,
      pinHash: 'hash',
    );
    await seedStore(db, operators: const <Operator>[cashier]);
    final shift = ShiftSession(
      id: 'shift-1',
      terminalId: idrTerminalConfig.terminalId,
      batchNumber: 1,
      batchStatus: BatchStatus.open,
      ownerOperatorId: cashier.id,
      activeOperatorId: cashier.id,
      openingFloatMinor: zeroIdr,
      status: ShiftStatus.open,
      openedAtServerMs: 1,
      openedAtMonotonicMs: 1,
    );
    await wal.saveShiftSession(shift);
    coordinator =
        AppRouteCoordinator(sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig))
          ..activeOperator = cashier
          ..activeShift = shift;
    addTearDown(coordinator.dispose);
  });

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 60));

  Future<QrisPaymentExecutionBloc> start([TenderType tender = TenderType.qris]) async {
    final bloc = QrisPaymentExecutionBloc(
      paymentGateway: bank,
      clock: clock,
      walRepository: wal,
      buildPayment: (key) => coordinator.buildPendingPayment(
        walRepository: wal,
        clock: clock,
        amountMinor: 25000,
        tenderType: tender,
        idempotencyKey: key,
      ),
      tenderType: tender,
      amountMinor: const Money(25000, idr),
      pollInterval: const Duration(milliseconds: 5),
      countdownInterval: const Duration(milliseconds: 5),
    )..add(const QrisPaymentExecutionAuthorizationStarted());
    addTearDown(bloc.close);
    await wait();
    return bloc;
  }

  Future<OrderStatus> orderStatus() async {
    final id = await db.select(db.orders).map((row) => row.id).getSingle();
    return (await wal.getOrderById(id))!.status;
  }

  Future<BootRecoveryState> recover() async {
    final recovery = BootRecoveryBloc(
      walRepository: wal,
      paymentGateway: bank,
      dualClock: clock,
      terminalId: idrTerminalConfig.terminalId,
      closeSplitPayment: (_) async => true,
      autoStartTicker: false,
    )..add(const BootRecoveryWalScanned());
    await wait();
    recovery.add(const BootRecoveryLegReconciliationRequested());
    await wait();
    await recovery.close();
    return recovery.state;
  }

  for (final tender in const <TenderType>[TenderType.qris, TenderType.virtualAccount]) {
    test('cancelling a ${tender.wireValue} payment cancels the code at the bank', () async {
      final bloc = await start(tender);
      bloc.add(const QrisPaymentExecutionCancelled());
      await wait();
      expect(bank.cancelled, <String>['code-1']);
      expect(bloc.state.cancelStatus, QrisCancelStatus.cancelled);
      expect(await wal.getUnresolvedLegs(), isEmpty);
      expect(await orderStatus(), OrderStatus.cancelled);
    });
  }

  test('a code that arrives after the cancel is cancelled too', () async {
    final delay = bank.codeDelay = Completer<void>();
    final bloc = await start();
    bloc.add(const QrisPaymentExecutionCancelled());
    await wait();
    expect(bloc.state.cancelStatus, QrisCancelStatus.cancelling);
    delay.complete();
    await wait();
    expect(bank.cancelled, <String>['code-1']);
    expect(bloc.state.cancelStatus, QrisCancelStatus.cancelled);
  });

  test('cancelling while the order cannot be saved still leaves the screen', () async {
    final saving = Completer<void>();
    final bloc = QrisPaymentExecutionBloc(
      paymentGateway: bank,
      clock: clock,
      walRepository: wal,
      buildPayment: (_) async {
        await saving.future;
        throw StateError('disk full');
      },
      tenderType: TenderType.qris,
      amountMinor: const Money(25000, idr),
    )..add(const QrisPaymentExecutionAuthorizationStarted());
    addTearDown(bloc.close);
    await wait();
    bloc.add(const QrisPaymentExecutionCancelled());
    await wait();
    saving.complete();
    await wait();
    expect(bank.codes, isEmpty);
    expect(bloc.state.cancelStatus, QrisCancelStatus.cancelled);
  });

  test('a customer who paid just before the cancel gets a finished sale', () async {
    final hold = bank.checkDelay = Completer<void>();
    final bloc = await start();
    bank.codes['code-1'] = PaymentLegState.paid;
    bloc.add(const QrisPaymentExecutionCancelled());
    hold.complete();
    await wait();
    expect(bank.cancelled, isEmpty);
    expect(bloc.state.isSettled, isTrue);
  });

  test('an old "paid" answer cannot finish a sale whose money was given back', () async {
    final bloc = await start();
    final hold = bank.checkDelay = Completer<void>();
    bank.codes['code-1'] = PaymentLegState.paid;
    await wait();
    bank.codes['code-1'] = PaymentLegState.inFlight;
    bloc.add(const QrisPaymentExecutionCancelled());
    await wait();
    hold.complete();
    await wait();
    expect(bloc.state.cancelStatus, QrisCancelStatus.cancelled);
    expect(bloc.state.isSettled, isFalse);
  });

  test('an unconfirmed cancel is shown, can be retried, and still notices a payment', () async {
    bank.isCancelReachable = false;
    final bloc = await start();
    bloc.add(const QrisPaymentExecutionCancelled());
    await wait();
    expect(bloc.state.cancelStatus, QrisCancelStatus.unconfirmed);
    expect(await wal.getUnresolvedLegs(), hasLength(1));

    bank.isCancelReachable = true;
    bloc.add(const QrisPaymentExecutionCancelled());
    await wait();
    expect(bloc.state.cancelStatus, QrisCancelStatus.cancelled);
  });

  test('a payment after an unconfirmed cancel still finishes the sale', () async {
    bank.isCancelReachable = false;
    final bloc = await start();
    bloc.add(const QrisPaymentExecutionCancelled());
    await wait();
    bank.codes['code-1'] = PaymentLegState.paid;
    await wait();
    expect(bloc.state.isSettled, isTrue);
  });

  test('leaving the payment screen any other way cancels the code', () async {
    final bloc = await start();
    await bloc.close();
    await wait();
    expect(bank.cancelled, <String>['code-1']);
    expect(await wal.getUnresolvedLegs(), isEmpty);
  });

  test('a new code cancels the expired one first', () async {
    final bloc = await start();
    clock.advanceMs(QrisExpiryGuard.qrTtlMs + QrisExpiryGuard.lateWebhookGraceMs + 1);
    await wait();
    bloc.add(const QrisPaymentExecutionAuthorizationStarted());
    await wait();
    expect(bank.cancelled, <String>['code-1']);
    expect(bloc.state.gatewayIntentId, 'code-2');
    expect((await wal.getUnresolvedLegs()).single.gatewayIntentId, 'code-2');
  });

  test('a cancel that failed offline is finished by the unfinished payment check', () async {
    bank.isCancelReachable = false;
    final bloc = await start();
    bloc.add(const QrisPaymentExecutionCancelled());
    await wait();
    await bloc.close();
    expect((await recover()).phase, BootRecoveryPhase.inquiryFailed);

    bank.isCancelReachable = true;
    expect((await recover()).phase, BootRecoveryPhase.resolved);
    expect(bank.cancelled, <String>['code-1']);
    expect(await orderStatus(), OrderStatus.cancelled);
  });

  test('a code the bank already cancelled is closed by the unfinished payment check', () async {
    bank.isCancelReachable = false;
    final bloc = await start();
    await bloc.close();
    bank.codes['code-1'] = PaymentLegState.reversed;
    expect((await recover()).phase, BootRecoveryPhase.resolved);
    expect(await wal.getUnresolvedLegs(), isEmpty);
  });
}
