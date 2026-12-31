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
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/presentation/bloc/qris_payment_execution_bloc.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

final class _QrGateway extends Fake implements PaymentGatewayPort {
  int codeCount = 0;
  int checkCount = 0;
  final Map<String, PaymentLegState> results = <String, PaymentLegState>{};

  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) async {
    codeCount++;
    return GatewayPaymentResult(
      state: PaymentLegState.inFlight,
      serverEventSeq: 1,
      gatewayIntentId: 'intent-$codeCount',
      qrPayload: 'QR-$codeCount',
    );
  }

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async {
    checkCount++;
    return GatewayPaymentResult(
      state: results[gatewayIntentId] ?? PaymentLegState.inFlight,
      serverEventSeq: 2,
      gatewayIntentId: gatewayIntentId,
    );
  }
}

void main() {
  late PosDatabase db;
  late WalDao wal;
  late FakeDualClock clock;
  late _QrGateway gateway;
  late QrisPaymentExecutionBloc bloc;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    clock = FakeDualClock();
    gateway = _QrGateway();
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
    final coordinator =
        AppRouteCoordinator(sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig))
          ..activeOperator = cashier
          ..activeShift = shift;
    addTearDown(coordinator.dispose);
    bloc = QrisPaymentExecutionBloc(
      paymentGateway: gateway,
      clock: clock,
      walRepository: wal,
      buildPayment: (key) => coordinator.buildPendingPayment(
        walRepository: wal,
        clock: clock,
        amountMinor: 25000,
        tenderType: TenderType.qris,
        idempotencyKey: key,
      ),
      tenderType: TenderType.qris,
      amountMinor: const Money(25000, idr),
      pollInterval: const Duration(milliseconds: 5),
      countdownInterval: const Duration(milliseconds: 5),
    )..add(const QrisPaymentExecutionAuthorizationStarted());
    await bloc.stream.firstWhere((state) => state.qrPayload == 'QR-1');
  });

  tearDown(() async {
    await bloc.close();
    await db.close();
  });

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 60));

  test('a payment that arrives just after the QR expires still finishes the sale', () async {
    clock.advanceMs(QrisExpiryGuard.qrTtlMs + 1000);
    await wait();
    expect(bloc.state.isExpired, isTrue);
    expect(bloc.state.isSettled, isFalse);

    gateway.results['intent-1'] = PaymentLegState.paid;
    await wait();
    expect(bloc.state.isSettled, isTrue);
    expect(bloc.state.gatewayIntentId, 'intent-1');
  });

  test('checking stops one minute after the QR expires', () async {
    clock.advanceMs(QrisExpiryGuard.qrTtlMs + QrisExpiryGuard.lateWebhookGraceMs + 1);
    await wait();
    final checksSoFar = gateway.checkCount;
    await wait();
    expect(gateway.checkCount, checksSoFar);
    expect(bloc.state.isExpired, isTrue);
  });

  test('a new QR is not made when the old one was already paid', () async {
    clock.advanceMs(QrisExpiryGuard.qrTtlMs + QrisExpiryGuard.lateWebhookGraceMs + 1);
    await wait();
    gateway.results['intent-1'] = PaymentLegState.paid;
    bloc.add(const QrisPaymentExecutionAuthorizationStarted());
    await wait();
    expect(gateway.codeCount, 1);
    expect(bloc.state.isSettled, isTrue);
    expect(bloc.state.savedPayment?.leg.id, (await wal.getUnresolvedLegs()).single.id);
  });

  test('an unpaid old QR is closed before a new one is made', () async {
    clock.advanceMs(QrisExpiryGuard.qrTtlMs + QrisExpiryGuard.lateWebhookGraceMs + 1);
    await wait();
    gateway.results['intent-1'] = PaymentLegState.expired;
    bloc.add(const QrisPaymentExecutionAuthorizationStarted());
    await wait();
    expect(gateway.codeCount, 2);
    expect(bloc.state.qrPayload, 'QR-2');
    expect(bloc.state.isExpired, isFalse);
    expect((await wal.getUnresolvedLegs()).single.gatewayIntentId, 'intent-2');
  });
}
