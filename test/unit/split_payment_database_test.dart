import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_state.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

enum _SavePoint { none, cardLeg, cardLedger, paidOrder }

final class _FlakyWalDao extends WalDao {
  _FlakyWalDao(super.db);

  _SavePoint failOnceAt = _SavePoint.none;

  void _failAt(_SavePoint point) {
    if (failOnceAt == point) {
      failOnceAt = _SavePoint.none;
      throw StateError('disk full');
    }
  }

  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async {
    if (leg.tenderType == TenderType.edcCard && leg.fsmState == PaymentLegState.paid) {
      _failAt(_SavePoint.cardLeg);
    }
    await super.updatePaymentLeg(leg);
  }

  @override
  Future<void> appendLedgerBatch(List<LedgerEntry> entries) async {
    if (entries.first.paymentLegId == 'leg-card') {
      _failAt(_SavePoint.cardLedger);
    }
    await super.appendLedgerBatch(entries);
  }

  @override
  Future<void> markOrderPaid(Order order) async {
    _failAt(_SavePoint.paidOrder);
    await super.markOrderPaid(order);
  }
}

final class _FixedClock implements DualClock {
  @override
  int get monotonicMs => 50000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _CountingEdc extends Fake implements EdcDriverPort {
  int saleCount = 0;
  EdcTerminalPhase outcome = EdcTerminalPhase.approved;
  bool losesConnection = false;

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) async* {
    saleCount++;
    if (losesConnection) {
      throw StateError('connection lost');
    }
    yield EdcFrame(phase: outcome, sanitizedMessage: 'Done', approvalCode: 'APPR1');
  }
}

final class _UnusedGateway extends Fake implements PaymentGatewayPort {}

const Order _lockedOrder = Order(
  id: 'ord-1',
  receiptNumber: 'RCP-1',
  shiftId: 'shift-1',
  operatorId: 'op-1',
  tax: idrTax,
  subtotalMinor: Money(120000, idr),
  discountMode: DiscountMode.none,
  discountMinor: zeroIdr,
  netTaxableMinor: Money(120000, idr),
  taxMinor: Money(11000, idr),
  cashRoundingMinor: zeroIdr,
  mdrMinor: zeroIdr,
  depositPaidMinor: Money(20000, idr),
  totalMinor: Money(111000, idr),
  refundableRemainingMinor: Money(111000, idr),
  status: OrderStatus.locked,
  version: 1,
  createdAtServerMs: 1735000000000,
  updatedAtServerMs: 1735000000000,
);

PaymentLeg _leg(String id, int index, TenderType tender, int amountMinor) => PaymentLeg(
  id: id,
  orderId: _lockedOrder.id,
  legIndex: index,
  idempotencyKey: 'idem-$id',
  tenderType: tender,
  amountMinor: Money(amountMinor, idr),
  fsmState: PaymentLegState.initiated,
  fsmRank: 0,
  serverEventSeq: 0,
  createdAtServerMs: 1735000000000,
  updatedAtServerMs: 1735000000000,
);

void main() {
  late PosDatabase database;
  late _FlakyWalDao dao;
  late _CountingEdc edc;
  late CheckoutSagaBloc bloc;

  Future<CheckoutSagaState> run() async {
    final finished = bloc.stream.firstWhere(
      (state) =>
          state.status == CheckoutSagaStatus.completed || state.status == CheckoutSagaStatus.failed,
    );
    bloc.add(const CheckoutSagaStarted());
    return finished;
  }

  Future<void> expectSavedOnceAsPaid() async {
    final orders = await database.select(database.orders).get();
    expect(orders, hasLength(1));
    expect(orders.single.status, OrderStatus.paid);
    expect(orders.single.version, 2);
    expect(await database.select(database.orderLineItems).get(), hasLength(1));
    final legs = await dao.getLegsForOrder(_lockedOrder.id);
    expect(legs.map((leg) => leg.fsmState), everyElement(PaymentLegState.paid));
    expect(legs, hasLength(2));
    final entries = await dao.getLedgerEntriesForOrder(_lockedOrder.id);
    final captures = entries.where((entry) => entry.entryType == LedgerEntryType.capture);
    expect(captures, hasLength(4));
    final deposits = entries.where((entry) => entry.entryType == LedgerEntryType.depositUse);
    expect(deposits.map((entry) => entry.accountCode), <AccountCode>[
      AccountCode.customerDeposits,
      AccountCode.grossSales,
    ]);
    expect(deposits.first.debitMinor, _lockedOrder.depositPaidMinor);
    expect(
      LedgerJournalEngine.verifyLedger(bloc.state.ledgerEntries, currency: idr).isValid,
      isTrue,
    );
  }

  setUp(() async {
    database = PosDatabase(NativeDatabase.memory());
    dao = _FlakyWalDao(database);
    edc = _CountingEdc();
    await dao.insertTerminalConfigIfAbsent(
      const TerminalConfig(
        moneySettings: idrStoreMoney,
        terminalId: 'POS-1',
        storeName: 'Store',
        branchCode: 'B-1',
        registerLabel: 'Register 01',
        defaultFloatMinor: Money(0, idr),
        inventoryTrackingEnabled: true,
      ),
    );
    await dao.insertOperatorIfAbsent(
      const Operator(
        id: 'op-1',
        displayName: 'Cashier',
        shortName: 'Cashier',
        role: OperatorRole.staff,
        pinHash: 'sha256:test',
      ),
    );
    await dao.saveShiftSession(
      const ShiftSession(
        id: 'shift-1',
        terminalId: 'POS-1',
        batchNumber: 1,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-1',
        activeOperatorId: 'op-1',
        openingFloatMinor: Money(0, idr),
        status: ShiftStatus.open,
        openedAtServerMs: 1735000000000,
        openedAtMonotonicMs: 1000,
      ),
    );
    await dao.commitOrderAndLegs(
      order: _lockedOrder,
      lineItems: const <OrderLineItem>[
        OrderLineItem(
          id: 'li-1',
          orderId: 'ord-1',
          sku: 'SKU-1',
          name: 'Item',
          unitPriceMinor: Money(100000, idr),
          quantity: 1,
          lineTotalMinor: Money(100000, idr),
        ),
      ],
      legs: <PaymentLeg>[
        _leg('leg-cash', 0, TenderType.cash, 50000),
        _leg('leg-card', 1, TenderType.edcCard, 61000),
      ],
    );
    bloc = CheckoutSagaBloc(
      cashRoundingStep: idrStoreMoney.cashRoundingStep,
      walRepository: dao,
      paymentGateway: _UnusedGateway(),
      edcDriver: edc,
      dualClock: _FixedClock(),
    )..add(const CheckoutSagaLoaded(orderId: 'ord-1'));
    await bloc.stream.firstWhere((state) => state.status == CheckoutSagaStatus.ready);
  });

  tearDown(() async {
    await bloc.close();
    await database.close();
  });

  test('a cash and card split is saved once as paid', () async {
    expect((await run()).status, CheckoutSagaStatus.completed);
    expect(edc.saleCount, 1);
    await expectSavedOnceAsPaid();
  });

  for (final point in _SavePoint.values.where((point) => point != _SavePoint.none)) {
    test('a save failure at ${point.name} is reported and retried without a new charge', () async {
      dao.failOnceAt = point;
      final failed = await run();
      expect(failed.status, CheckoutSagaStatus.failed);
      expect(failed.errorMessage?.code, NoticeCode.splitSaveFailed);
      expect(failed.canStart, isTrue);

      expect((await run()).status, CheckoutSagaStatus.completed);
      expect(edc.saleCount, 1);
      await expectSavedOnceAsPaid();
    });
  }

  test('two quick retries save once and never charge again', () async {
    dao.failOnceAt = _SavePoint.paidOrder;
    await run();
    bloc.add(const CheckoutSagaStarted());
    expect((await run()).status, CheckoutSagaStatus.completed);
    expect(edc.saleCount, 1);
    await expectSavedOnceAsPaid();
  });

  for (final phase in <EdcTerminalPhase>[
    EdcTerminalPhase.disconnected,
    EdcTerminalPhase.authorizing,
  ]) {
    test('a card payment that ends at ${phase.name} is saved as unknown', () async {
      edc.outcome = phase;
      final failed = await run();
      expect(failed.errorMessage?.code, NoticeCode.splitPaymentUnconfirmed);
      expect(failed.errorMessage?.count, 2);
      expect(failed.canStart, isFalse);
      final unresolved = await dao.getUnresolvedLegs();
      expect(unresolved.single.id, 'leg-card');
      expect(unresolved.single.fsmState, PaymentLegState.unknownTimeout);
    });
  }

  test('a lost card terminal connection cannot be retried blindly', () async {
    edc.losesConnection = true;
    final failed = await run();
    expect(failed.errorMessage?.code, NoticeCode.splitPaymentUnconfirmed);
    expect(failed.errorMessage?.count, 2);
    expect(failed.canStart, isFalse);
  });

  test('a declined card is reported and leaves the order unpaid', () async {
    edc.outcome = EdcTerminalPhase.declined;
    final failed = await run();
    expect(failed.errorMessage?.code, NoticeCode.splitPaymentFailed);
    expect(failed.canStart, isFalse);
    expect((await dao.getOrderById('ord-1'))?.status, OrderStatus.locked);
  });

  test('an order that is not locked cannot be marked as paid again', () async {
    await run();
    await expectLater(
      dao.markOrderPaid(_lockedOrder.copyWith(status: OrderStatus.paid, version: 2)),
      throwsA(isA<OrderNotLockedException>()),
    );
  });
}
