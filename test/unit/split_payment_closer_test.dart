import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_ledger_writer.dart';
import 'package:pos/features/payment_execution/application/split_payment_closer.dart';
import 'package:pos/features/payment_execution/application/split_payment_closure.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

final class _HoldGateway extends Fake implements PaymentGatewayPort {
  PaymentLegState commitState = PaymentLegState.paid;
  PaymentLegState releaseState = PaymentLegState.reversed;
  final List<String> calls = <String>[];

  @override
  Future<GatewayPaymentResult> commitHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) async {
    calls.add('commit $gatewayIntentId');
    return GatewayPaymentResult(state: commitState, serverEventSeq: 0);
  }

  @override
  Future<GatewayPaymentResult> releaseHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) async {
    calls.add('release $gatewayIntentId');
    return GatewayPaymentResult(state: releaseState, serverEventSeq: 0);
  }
}

void main() {
  late PosDatabase db;
  late WalDao wal;
  late _HoldGateway gateway;
  late SplitPaymentCloser closer;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    gateway = _HoldGateway();
    closer = SplitPaymentCloser(
      walRepository: wal,
      paymentGateway: gateway,
      dualClock: FakeDualClock(),
      cashRoundingStep: idrStoreMoney.cashRoundingStep,
    );
    await seedStore(db);
    await wal.insertOperatorIfAbsent(
      const Operator(
        id: 'op-1',
        displayName: 'Cashier',
        shortName: 'Cashier',
        role: OperatorRole.staff,
        pinHash: 'hash',
      ),
    );
    await wal.saveShiftSession(
      ShiftSession(
        id: 'shift-1',
        terminalId: idrTerminalConfig.terminalId,
        batchNumber: 1,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-1',
        activeOperatorId: 'op-1',
        openingFloatMinor: zeroIdr,
        status: ShiftStatus.open,
        openedAtServerMs: 1,
        openedAtMonotonicMs: 1,
      ),
    );
  });

  tearDown(() => db.close());

  Future<void> saveSplit(List<(TenderType, PaymentLegState)> parts) async {
    final order = _order(Money(10000 * parts.length, idr));
    final legs = <PaymentLeg>[
      for (final (index, (tender, state)) in parts.indexed) _leg(index, tender, state),
    ];
    await wal.commitOrderAndLegs(order: order, lineItems: const <OrderLineItem>[], legs: legs);
    var hash = LedgerJournalEngine.genesisHash;
    for (final leg in legs.where((leg) => leg.fsmState == PaymentLegState.held)) {
      final batch = await CheckoutSagaLedgerWriter(
        walRepository: wal,
        cashRoundingStep: idrStoreMoney.cashRoundingStep,
      ).recordHoldReserve(order: order, leg: leg, previousHash: hash, createdAtServerMs: 1);
      hash = batch.lastHash;
    }
  }

  Future<List<PaymentLegState>> legStates() async =>
      (await wal.getLegsForOrder('ord-1')).map((leg) => leg.fsmState).toList();

  Future<OrderStatus?> orderStatus() async => (await wal.getOrderById('ord-1'))?.status;

  test('a reserved payment is released when the split is given up', () async {
    await saveSplit([
      (TenderType.qris, PaymentLegState.held),
      (TenderType.edcCard, PaymentLegState.failed),
    ]);
    expect(await closer.close('ord-1'), SplitPaymentClosure.cancelled);
    expect(gateway.calls, <String>['release intent-0']);
    expect(await legStates(), [PaymentLegState.reversed, PaymentLegState.failed]);
    expect(await orderStatus(), OrderStatus.cancelled);
    expect(await wal.getUnresolvedLegs(), isEmpty);
    expect(await wal.getOpenExceptions(), isEmpty);
    final ledger = await wal.getLedgerEntriesForOrder('ord-1');
    expect(ledger, hasLength(4));
    expect(LedgerJournalEngine.verifyLedger(ledger, currency: idr).isValid, isTrue);
  });

  test('a part that never started is closed and a paid part goes to a supervisor', () async {
    await saveSplit([
      (TenderType.cash, PaymentLegState.paid),
      (TenderType.edcCard, PaymentLegState.initiated),
    ]);
    expect(await closer.close('ord-1'), SplitPaymentClosure.cancelled);
    expect(await legStates(), [PaymentLegState.paid, PaymentLegState.expired]);
    final review = (await wal.getOpenExceptions()).single;
    expect(review.type, ExceptionType.chargedAfterCancel);
    expect(review.amountMinor, const Money(10000, idr));
    expect(await closer.close('ord-1'), SplitPaymentClosure.notOpen);
  });

  test('a split whose parts were all collected becomes a completed sale', () async {
    await saveSplit([
      (TenderType.qris, PaymentLegState.held),
      (TenderType.edcCard, PaymentLegState.paid),
    ]);
    expect(await closer.close('ord-1'), SplitPaymentClosure.completed);
    expect(gateway.calls, <String>['commit intent-0']);
    expect(await orderStatus(), OrderStatus.paid);
    expect(await wal.getOpenExceptions(), isEmpty);
    expect(
      LedgerJournalEngine.verifyLedger(
        await wal.getLedgerEntriesForOrder('ord-1'),
        currency: idr,
      ).isValid,
      isTrue,
    );
  });

  test('an expired reservation cancels the split and flags the other paid part', () async {
    gateway.commitState = PaymentLegState.failed;
    await saveSplit([
      (TenderType.qris, PaymentLegState.held),
      (TenderType.edcCard, PaymentLegState.paid),
    ]);
    expect(await closer.close('ord-1'), SplitPaymentClosure.cancelled);
    expect(await legStates(), [PaymentLegState.reversed, PaymentLegState.paid]);
    expect((await wal.getOpenExceptions()).single.paymentLegId, 'leg-1');
  });

  test('a refused release goes to a supervisor', () async {
    gateway.releaseState = PaymentLegState.failed;
    await saveSplit([
      (TenderType.qris, PaymentLegState.held),
      (TenderType.edcCard, PaymentLegState.failed),
    ]);
    expect(await closer.close('ord-1'), SplitPaymentClosure.cancelled);
    expect((await wal.getOpenExceptions()).single.paymentLegId, 'leg-0');
    expect(await wal.getUnresolvedLegs(), isEmpty);
  });

  test('nothing is decided while the gateway is unreachable, and it can be retried', () async {
    gateway.releaseState = PaymentLegState.unknownTimeout;
    await saveSplit([
      (TenderType.qris, PaymentLegState.held),
      (TenderType.edcCard, PaymentLegState.failed),
    ]);
    expect(await closer.close('ord-1'), SplitPaymentClosure.unconfirmed);
    expect(await orderStatus(), OrderStatus.locked);
    expect(await wal.getOpenSplitOrderIds(), <String>['ord-1']);

    gateway.releaseState = PaymentLegState.reversed;
    expect(await closer.close('ord-1'), SplitPaymentClosure.cancelled);
    expect(await wal.getOpenSplitOrderIds(), isEmpty);
  });

  test('a split with an unconfirmed payment is left for the payment check', () async {
    await saveSplit([
      (TenderType.qris, PaymentLegState.held),
      (TenderType.edcCard, PaymentLegState.unknownTimeout),
    ]);
    expect(await closer.close('ord-1'), SplitPaymentClosure.unconfirmed);
    expect(gateway.calls, isEmpty);
  });
}

Order _order(Money total) => Order(
  id: 'ord-1',
  receiptNumber: 'RCP-1',
  shiftId: 'shift-1',
  operatorId: 'op-1',
  tax: idrTax,
  subtotalMinor: total,
  discountMode: DiscountMode.none,
  discountMinor: zeroIdr,
  netTaxableMinor: total,
  taxMinor: zeroIdr,
  cashRoundingMinor: zeroIdr,
  mdrMinor: zeroIdr,
  totalMinor: total,
  refundableRemainingMinor: total,
  status: OrderStatus.locked,
  version: 1,
  createdAtServerMs: 1,
  updatedAtServerMs: 1,
);

PaymentLeg _leg(int index, TenderType tender, PaymentLegState state) => PaymentLeg(
  id: 'leg-$index',
  orderId: 'ord-1',
  legIndex: index,
  idempotencyKey: 'key-$index',
  gatewayIntentId: 'intent-$index',
  tenderType: tender,
  amountMinor: const Money(10000, idr),
  fsmState: state,
  fsmRank: state.rank,
  serverEventSeq: 1,
  createdAtServerMs: 1,
  updatedAtServerMs: 1,
);
