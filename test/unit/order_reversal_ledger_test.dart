import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/order_void.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/ledger/reversal_rejected_exception.dart';
import 'package:pos/domain/ledger/single_payment_completer.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_ledger_writer.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_progress.dart';

import 'support/store_money_fixtures.dart';

const int _soldAt = 1735000000000;

final ShiftSession _shift = ShiftSession(
  id: 'shift-1',
  terminalId: idrTerminalConfig.terminalId,
  batchNumber: 1,
  batchStatus: BatchStatus.open,
  ownerOperatorId: 'op-1',
  activeOperatorId: 'op-1',
  openingFloatMinor: zeroIdr,
  status: ShiftStatus.open,
  openedAtServerMs: _soldAt,
  openedAtMonotonicMs: 1,
);

void main() {
  late PosDatabase db;
  late WalDao wal;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    await seedStore(
      db,
      operators: const <Operator>[
        Operator(
          id: 'op-1',
          displayName: 'Supervisor',
          shortName: 'Super',
          role: OperatorRole.supervisor,
          pinHash: 'none',
        ),
      ],
    );
    await wal.saveShiftSession(_shift);
  });

  tearDown(() => db.close());

  Order order({required int total, int tax = 0, int mdr = 0, int rounding = 0, int? credit}) =>
      Order(
        id: 'ord-1',
        receiptNumber: 'RCP-1',
        shiftId: _shift.id,
        operatorId: 'op-1',
        tax: idrTax,
        subtotalMinor: Money(total, idr),
        discountMode: DiscountMode.none,
        discountMinor: zeroIdr,
        netTaxableMinor: Money(total, idr),
        taxMinor: Money(tax, idr),
        cashRoundingMinor: Money(rounding, idr),
        mdrMinor: Money(mdr, idr),
        depositPaidMinor: credit == null ? null : Money(credit, idr),
        totalMinor: Money(total, idr),
        refundableRemainingMinor: Money(total + (credit ?? 0), idr),
        status: OrderStatus.locked,
        version: 1,
        createdAtServerMs: _soldAt,
        updatedAtServerMs: _soldAt,
      );

  PaymentLeg leg(int index, TenderType tender, int amount, PaymentLegState state) => PaymentLeg(
    id: 'leg-$index',
    orderId: 'ord-1',
    legIndex: index,
    idempotencyKey: 'pay-$index',
    tenderType: tender,
    amountMinor: Money(amount, idr),
    fsmState: state,
    fsmRank: state.rank,
    serverEventSeq: 1,
    createdAtServerMs: _soldAt,
    updatedAtServerMs: _soldAt,
  );

  Future<void> sell(Order sale, {TenderType tender = TenderType.edcCard}) async {
    final paid = leg(0, tender, sale.totalMinor.minor, PaymentLegState.paid);
    await wal.commitOrderAndLegs(
      order: sale,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[paid],
    );
    await SinglePaymentCompleter(wal).completePaidLeg(paid);
  }

  Future<void> sellForCreditOnly(Order sale) async {
    await wal.commitOrderAndLegs(
      order: sale,
      lineItems: const <OrderLineItem>[],
      legs: const <PaymentLeg>[],
    );
    await SinglePaymentCompleter(wal).completeWithNothingDue(sale, paidAtServerMs: _soldAt);
  }

  Future<void> sellSplitOverCashAndHeldWallet(Order sale, {required int cash}) async {
    final legs = <PaymentLeg>[
      leg(0, TenderType.cash, cash, PaymentLegState.paid),
      leg(1, TenderType.qris, sale.totalMinor.minor - cash, PaymentLegState.held),
    ];
    await wal.commitOrderAndLegs(order: sale, lineItems: const <OrderLineItem>[], legs: legs);
    final progress = CheckoutSagaProgress(
      order: sale,
      legs: legs,
      entries: const <LedgerEntry>[],
      lastHash: LedgerJournalEngine.genesisHash,
      walRepository: wal,
      ledgerWriter: CheckoutSagaLedgerWriter(
        walRepository: wal,
        cashRoundingStep: idrStoreMoney.cashRoundingStep,
      ),
    );
    await progress.saveLeg(1, createdAtServerMs: _soldAt);
    await progress.saveLeg(0, createdAtServerMs: _soldAt);
    progress.legs[1] = legs[1].copyWith(
      fsmState: PaymentLegState.paid,
      fsmRank: PaymentLegState.paid.rank,
    );
    await progress.saveLeg(1, createdAtServerMs: _soldAt);
    await wal.markOrderPaid(sale.copyWith(version: 2));
  }

  RefundRecord refundOf(int number, int amount, {String? legId = 'leg-0'}) => RefundRecord(
    id: 'refund-$number',
    orderId: 'ord-1',
    paymentLegId: legId,
    idempotencyKey: 'refund-key-$number',
    amountMinor: Money(amount, idr),
    reasonCode: StructuredReasonCode.customerCancellation,
    authorizedBySupervisorId: 'op-1',
    gatewayRefundRef: 'ref-$number',
    createdAtServerMs: _soldAt,
  );

  Future<void> refund(int number, int amount, {String? legId = 'leg-0'}) async {
    final current = await wal.getOrderById('ord-1');
    await wal.applyRefundWithOcc(
      refund: refundOf(number, amount, legId: legId),
      expectedVersion: current!.version,
    );
  }

  const orderVoid = OrderVoid(
    id: 'void-1',
    orderId: 'ord-1',
    idempotencyKey: 'void-key-1',
    reasonCode: StructuredReasonCode.customerCancellation,
    authorizedBySupervisorId: 'op-1',
    gatewayRefsByLegId: <String, String>{'leg-0': 'gw-0'},
    createdAtServerMs: _soldAt,
  );

  Future<void> voidOrder() => wal.applyVoidWithOcc(orderVoid: orderVoid, expectedVersion: 2);

  Future<Map<AccountCode, int>> verifiedBalances() async {
    final entries = await wal.getLedgerEntriesForOrder('ord-1');
    expect(LedgerJournalEngine.verifyLedger(entries, currency: idr).errors, isEmpty);
    final result = <AccountCode, int>{};
    for (final entry in entries) {
      result[entry.accountCode] =
          (result[entry.accountCode] ?? 0) + entry.debitMinor.minor - entry.creditMinor.minor;
    }
    return result..removeWhere((_, balance) => balance == 0);
  }

  Future<void> expectOrder(
    OrderStatus status, {
    required int remaining,
    required int version,
  }) async {
    final saved = await wal.getOrderById('ord-1');
    expect(saved?.status, status);
    expect(saved?.refundableRemainingMinor, Money(remaining, idr));
    expect(saved?.version, version);
  }

  test('a full void cancels every account, including tax, fee, and credit', () async {
    await sell(order(total: 111000, tax: 11000, mdr: 777, credit: 20000));
    await voidOrder();

    expect(await verifiedBalances(), isEmpty);
    await expectOrder(OrderStatus.voided, remaining: 0, version: 3);
    final legs = await wal.getLegsForOrder('ord-1');
    expect(legs.single.fsmState, PaymentLegState.reversed);
    expect(await wal.getPaidLegsInBatch(1), isEmpty);
    final records = await db.select(db.refundRecords).get();
    expect(records.map((record) => (record.paymentLegId, record.amountMinor)), <(String?, int)>[
      ('leg-0', 111000),
      (null, 20000),
    ]);
    expect(records.map((record) => record.gatewayRefundRef), <String?>['gw-0', null]);
  });

  test('a void of a rounded cash sale also cancels the rounding', () async {
    await sell(order(total: 111000, tax: 11000, rounding: -15), tender: TenderType.cash);
    await voidOrder();
    expect(await verifiedBalances(), isEmpty);
  });

  test('a void that is sent again posts nothing new', () async {
    await sell(order(total: 50000));
    await voidOrder();
    final posted = await wal.getLedgerEntriesForOrder('ord-1');
    await voidOrder();
    expect(await wal.getLedgerEntriesForOrder('ord-1'), posted);
    expect(await db.select(db.refundRecords).get(), hasLength(1));
    await expectOrder(OrderStatus.voided, remaining: 0, version: 3);
  });

  test('a void is refused after the batch is settled or after a refund', () async {
    await sell(order(total: 50000));
    await wal.saveShiftSession(_shift.copyWith(batchStatus: BatchStatus.settled));
    await expectLater(voidOrder(), throwsA(isA<ReversalRejectedException>()));
    await wal.saveShiftSession(_shift);
    await refund(1, 1000);
    await expectLater(voidOrder(), throwsA(isA<ConcurrentRefundException>()));
    await expectLater(
      wal.applyVoidWithOcc(orderVoid: orderVoid, expectedVersion: 3),
      throwsA(isA<ConcurrentRefundException>()),
    );
    expect((await verifiedBalances())[AccountCode.merchantClearing], 49000);
  });

  test('repeated part refunds return all the tax and leave only the card fee', () async {
    await sell(order(total: 100000, tax: 9911, mdr: 700));
    await refund(1, 33333);
    final afterFirst = await verifiedBalances();
    expect(afterFirst[AccountCode.taxPayable], -9911 + 3303);
    expect(afterFirst[AccountCode.merchantClearing], 100000 - 700 - 33333);
    await expectOrder(OrderStatus.partiallyRefunded, remaining: 66667, version: 3);

    await refund(2, 33333);
    await refund(3, 33334);
    expect(await verifiedBalances(), <AccountCode, int>{
      AccountCode.mdrExpense: 700,
      AccountCode.merchantClearing: -700,
    });
    await expectOrder(OrderStatus.voided, remaining: 0, version: 5);
  });

  test('more than ten ledger rows at the same time still form one chain', () async {
    await sell(order(total: 100000, tax: 9911, mdr: 700));
    for (var number = 1; number <= 12; number++) {
      await refund(number, 1000);
    }
    expect((await verifiedBalances())[AccountCode.merchantClearing], 100000 - 700 - 12000);
  });

  test('a full refund of a rounded cash sale also returns the rounding', () async {
    await sell(order(total: 111000, tax: 11000, rounding: 25), tender: TenderType.cash);
    await refund(1, 100000);
    expect((await verifiedBalances())[AccountCode.roundingAdj], -25);
    await refund(2, 11000);
    expect(await verifiedBalances(), isEmpty);
  });

  test('a refund that is sent again posts once, even with an old version', () async {
    await sell(order(total: 50000, tax: 5000));
    await wal.applyRefundWithOcc(refund: refundOf(1, 20000), expectedVersion: 2);
    final posted = await wal.getLedgerEntriesForOrder('ord-1');
    await wal.applyRefundWithOcc(refund: refundOf(1, 20000), expectedVersion: 2);
    await wal.applyRefundWithOcc(refund: refundOf(1, 20000), expectedVersion: 3);
    expect(await wal.getLedgerEntriesForOrder('ord-1'), posted);
    await expectOrder(OrderStatus.partiallyRefunded, remaining: 30000, version: 3);

    await expectLater(
      wal.applyRefundWithOcc(refund: refundOf(1, 10000), expectedVersion: 3),
      throwsA(isA<ReversalRejectedException>()),
    );
    await verifiedBalances();
  });

  test('a refund that cannot be posted leaves the order unchanged', () async {
    await sell(order(total: 50000, credit: 10000));
    final posted = await wal.getLedgerEntriesForOrder('ord-1');
    await expectLater(refund(1, 50001), throwsA(isA<ReversalRejectedException>()));
    await expectLater(refund(2, 1000, legId: 'leg-9'), throwsA(isA<ReversalRejectedException>()));
    expect(await wal.getLedgerEntriesForOrder('ord-1'), posted);
    expect(await db.select(db.refundRecords).get(), isEmpty);
    await expectOrder(OrderStatus.paid, remaining: 60000, version: 2);
  });

  test('a split payment is refunded from the account each payment went to', () async {
    await sellSplitOverCashAndHeldWallet(order(total: 111000, tax: 11000), cash: 50000);
    await refund(1, 61000, legId: 'leg-1');
    final afterWallet = await verifiedBalances();
    expect(afterWallet.containsKey(AccountCode.walletEscrow), isFalse);
    expect(afterWallet[AccountCode.cash], 50000);

    await expectLater(refund(2, 50001), throwsA(isA<ConcurrentRefundException>()));
    await refund(3, 50000);
    expect(await verifiedBalances(), isEmpty);
    await expectOrder(OrderStatus.voided, remaining: 0, version: 4);
  });

  test('one payment of a split cannot be refunded for more than it paid', () async {
    await sellSplitOverCashAndHeldWallet(order(total: 111000, tax: 11000), cash: 50000);
    await expectLater(refund(1, 50001), throwsA(isA<ReversalRejectedException>()));
    await verifiedBalances();
  });

  test('a void of a split payment cancels every payment and the credit', () async {
    await sellSplitOverCashAndHeldWallet(
      order(total: 111000, tax: 11000, mdr: 427, credit: 20000),
      cash: 50000,
    );
    await voidOrder();
    expect(await verifiedBalances(), isEmpty);
    final legs = await wal.getLegsForOrder('ord-1');
    expect(legs.map((saved) => saved.fsmState), everyElement(PaymentLegState.reversed));
    expect(await db.select(db.refundRecords).get(), hasLength(3));
  });

  test('the payment is refunded before the booking credit', () async {
    await sell(order(total: 111000, tax: 11000, credit: 20000));
    await refund(1, 50000);
    expect((await verifiedBalances())[AccountCode.customerDeposits], 20000);
    await expectLater(refund(2, 1000, legId: null), throwsA(isA<ReversalRejectedException>()));

    await refund(3, 61000);
    await refund(4, 5000, legId: null);
    expect((await verifiedBalances())[AccountCode.customerDeposits], 15000);
    await expectOrder(OrderStatus.partiallyRefunded, remaining: 15000, version: 5);
    await refund(5, 15000, legId: null);
    expect(await verifiedBalances(), isEmpty);
    await expectOrder(OrderStatus.voided, remaining: 0, version: 6);
  });

  test('a bill paid only with credit can be refunded in parts', () async {
    await sellForCreditOnly(order(total: 0, tax: 11000, credit: 111000));
    await refund(1, 11100, legId: null);
    expect(await verifiedBalances(), <AccountCode, int>{
      AccountCode.customerDeposits: 99900,
      AccountCode.grossSales: -90000,
      AccountCode.taxPayable: -9900,
    });
    await refund(2, 99900, legId: null);
    expect(await verifiedBalances(), isEmpty);
  });

  test('a bill paid only with credit can be voided once', () async {
    await sellForCreditOnly(order(total: 0, tax: 11000, credit: 111000));
    await voidOrder();
    await voidOrder();
    expect(await verifiedBalances(), isEmpty);
    await expectOrder(OrderStatus.voided, remaining: 0, version: 3);
  });

  test('a refunded reseller part payment comes out of customer deposits', () async {
    final paid = leg(0, TenderType.virtualAccount, 40000, PaymentLegState.paid);
    await wal.commitOrderAndLegs(
      order: order(total: 40000, tax: 7000).copyWith(status: OrderStatus.paid, version: 2),
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[paid],
    );
    await wal.appendLedgerBatch(
      const LedgerJournalEngine()
          .buildCaptureBatch(
            journalBatchId: 'batch-ord-1',
            orderId: 'ord-1',
            paymentLegId: paid.id,
            tenderType: paid.tenderType,
            amountMinor: paid.amountMinor,
            previousHash: LedgerJournalEngine.genesisHash,
            createdAtServerMs: _soldAt,
            creditAccount: AccountCode.customerDeposits,
          )
          .entries,
    );
    await refund(1, 15000);
    expect(await verifiedBalances(), <AccountCode, int>{
      AccountCode.merchantClearing: 25000,
      AccountCode.customerDeposits: -25000,
    });
    await refund(2, 25000);
    expect(await verifiedBalances(), isEmpty);
  });
}
