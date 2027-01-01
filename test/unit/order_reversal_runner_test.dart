import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/order_reversal_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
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
import 'package:pos/domain/ledger/single_payment_completer.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/order_reversal_planner.dart';
import 'package:pos/features/supervisor_console/application/order_reversal_runner.dart';
import 'package:pos/features/supervisor_console/application/reversal_approval.dart';
import 'package:pos/features/supervisor_console/application/reversal_outcome.dart';
import 'package:pos/features/supervisor_console/application/reversal_part.dart';
import 'package:pos/features/supervisor_console/application/reversal_problem.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

const GatewayPaymentResult _reversed = GatewayPaymentResult(
  state: PaymentLegState.reversed,
  serverEventSeq: 2,
);
const GatewayPaymentResult _paid = GatewayPaymentResult(
  state: PaymentLegState.paid,
  serverEventSeq: 2,
);
const GatewayPaymentResult _noAnswer = GatewayPaymentResult(
  state: PaymentLegState.unknownTimeout,
  serverEventSeq: 2,
  errorCode: 'GATEWAY_RECEIVE_TIMEOUT',
);
const GatewayPaymentResult _refused = GatewayPaymentResult(
  state: PaymentLegState.failed,
  serverEventSeq: 2,
  errorCode: 'REFUSED',
);

final class _Bank extends Fake implements PaymentGatewayPort {
  GatewayPaymentResult answer = _reversed;
  GatewayPaymentResult status = _paid;
  final List<(String, int)> refunds = <(String, int)>[];
  int voids = 0;

  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) async {
    voids += 1;
    return answer;
  }

  @override
  Future<GatewayPaymentResult> refundPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required Money amountMinor,
    required String reasonCode,
  }) async {
    refunds.add((idempotencyKey, amountMinor.minor));
    return answer;
  }

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async => status;
}

void main() {
  const approval = ReversalApproval(
    supervisorId: 'op-1',
    reasonCode: StructuredReasonCode.customerCancellation,
  );
  late PosDatabase db;
  late WalDao wal;
  late OrderReversalDao reversals;
  late _Bank bank;
  late FakeDualClock clock;
  late OrderReversalPlanner planner;
  late OrderReversalRunner runner;
  late ShiftSession shift;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    reversals = OrderReversalDao(db);
    bank = _Bank();
    clock = FakeDualClock();
    planner = OrderReversalPlanner(walRepository: wal, reversals: reversals, clock: clock);
    runner = OrderReversalRunner(walRepository: wal, paymentGateway: bank, clock: clock);
    shift = ShiftSession(
      id: 'shift-1',
      terminalId: idrTerminalConfig.terminalId,
      batchNumber: 1,
      batchStatus: BatchStatus.open,
      ownerOperatorId: 'op-1',
      activeOperatorId: 'op-1',
      openingFloatMinor: zeroIdr,
      status: ShiftStatus.open,
      openedAtServerMs: clock.serverSyncedMs,
      openedAtMonotonicMs: 1,
    );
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
    await wal.saveShiftSession(shift);
  });

  tearDown(() => db.close());

  Future<void> sell(TenderType tender, int total, {String id = 'ord-1', int credit = 0}) async {
    final now = clock.serverSyncedMs;
    final order = Order(
      id: id,
      receiptNumber: 'RCP-$id',
      shiftId: shift.id,
      operatorId: 'op-1',
      tax: idrTax,
      subtotalMinor: Money(total, idr),
      discountMode: DiscountMode.none,
      discountMinor: zeroIdr,
      netTaxableMinor: Money(total, idr),
      taxMinor: zeroIdr,
      cashRoundingMinor: zeroIdr,
      mdrMinor: zeroIdr,
      depositPaidMinor: credit == 0 ? null : Money(credit, idr),
      totalMinor: Money(total, idr),
      refundableRemainingMinor: Money(total + credit, idr),
      status: OrderStatus.locked,
      version: 1,
      createdAtServerMs: now,
      updatedAtServerMs: now,
    );
    final leg = PaymentLeg(
      id: '$id-leg',
      orderId: id,
      legIndex: 0,
      idempotencyKey: '$id-pay',
      tenderType: tender,
      amountMinor: Money(total, idr),
      fsmState: PaymentLegState.paid,
      fsmRank: PaymentLegState.paid.rank,
      serverEventSeq: 1,
      gatewayIntentId: tender == TenderType.qris ? '$id-bank' : null,
      cardTokenHash: tender == TenderType.edcCard ? 'card-1' : null,
      createdAtServerMs: now,
      updatedAtServerMs: now,
    );
    await wal.commitOrderAndLegs(
      order: order,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[leg],
    );
    await SinglePaymentCompleter(wal).completePaidLeg(leg);
  }

  Future<void> closeShift() => wal.settleShift(
    shift: shift.copyWith(
      batchStatus: BatchStatus.settled,
      status: ShiftStatus.closed,
      closedAtServerMs: clock.serverSyncedMs,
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
      closedAtServerMs: clock.serverSyncedMs,
    ),
  );

  Future<String?> noCard(ReversalPart part) => fail('no card step expected');

  Future<ReversalOutcome> voidSale({
    String id = 'ord-1',
    CardReferenceRequest? askCardReference,
  }) async => runner.executeVoid(
    (await planner.plan(id))!,
    approval,
    askCardReference: askCardReference ?? noCard,
  );

  Future<ReversalOutcome> refund(
    int amount, {
    String id = 'ord-1',
    CardReferenceRequest? askCardReference,
  }) async => runner.executeRefund(
    (await planner.plan(id))!,
    approval,
    amount: Money(amount, idr),
    askCardReference: askCardReference ?? noCard,
  );

  Future<void> expectBalanced({String id = 'ord-1'}) async {
    final entries = await wal.getLedgerEntriesForOrder(id);
    expect(LedgerJournalEngine.verifyLedger(entries, currency: idr).errors, isEmpty);
  }

  test('a cash void hands the cash back and cancels the sale', () async {
    await sell(TenderType.cash, 50000);
    final outcome = await voidSale();
    expect(outcome.problem, isNull);
    expect(outcome.returned.single.amount, const Money(50000, idr));
    expect((await wal.getOrderById('ord-1'))?.status, OrderStatus.voided);
    expect(await wal.getOpenExceptions(), isEmpty);
    await expectBalanced();
  });

  test('a card void is saved only with the terminal reference', () async {
    await sell(TenderType.edcCard, 70000);
    final cancelled = await voidSale(askCardReference: (_) async => null);
    expect(cancelled.problem, ReversalProblem.cardNotConfirmed);
    expect((await wal.getOrderById('ord-1'))?.status, OrderStatus.paid);
    expect(await wal.getOpenExceptions(), isEmpty);

    final outcome = await voidSale(askCardReference: (_) async => 'RRN-9');
    expect(outcome.problem, isNull);
    final saved = await reversals.getRefundsForOrder('ord-1');
    expect(saved.single.gatewayRefundRef, 'RRN-9');
    await expectBalanced();
  });

  test('an unanswered bank void stays open until the bank confirms', () async {
    await sell(TenderType.qris, 40000);
    bank
      ..answer = _noAnswer
      ..status = _noAnswer;
    expect((await voidSale()).problem, ReversalProblem.bankUnconfirmed);
    expect((await wal.getOrderById('ord-1'))?.status, OrderStatus.paid);
    expect((await wal.getOpenExceptions()).single.orderId, 'ord-1');

    bank.status = _reversed;
    expect((await voidSale()).problem, isNull);
    expect((await wal.getOrderById('ord-1'))?.status, OrderStatus.voided);
    expect(await wal.getOpenExceptions(), isEmpty);
    await expectBalanced();
  });

  test('a refused bank void changes nothing', () async {
    await sell(TenderType.qris, 40000);
    bank.answer = _refused;
    expect((await voidSale()).problem, ReversalProblem.bankRefused);
    expect((await wal.getOrderById('ord-1'))?.status, OrderStatus.paid);
    expect(await wal.getOpenExceptions(), isEmpty);
  });

  test('the bank is not asked when the sale changed after it was opened', () async {
    await sell(TenderType.qris, 40000);
    final stale = (await planner.plan('ord-1'))!;
    expect((await voidSale()).problem, isNull);
    final again = await runner.executeVoid(stale, approval, askCardReference: noCard);
    expect(again.problem, ReversalProblem.notSaved);
    expect(bank.voids, 1);
    expect(await wal.getOpenExceptions(), isEmpty);
  });

  test('closing the shift turns void into refund', () async {
    await sell(TenderType.cash, 50000);
    expect((await planner.plan('ord-1'))?.isVoid, isTrue);
    await closeShift();
    expect((await planner.plan('ord-1'))?.isVoid, isFalse);
    expect((await wal.getLegsForOrder('ord-1')).single.fsmState, PaymentLegState.settled);
  });

  test('partial refunds return the payment first and then the credit', () async {
    await sell(TenderType.cash, 50000, credit: 20000);
    await closeShift();
    expect((await refund(30000)).returned.single.isCash, isTrue);
    final second = await refund(30000);
    expect(second.problem, isNull);
    expect(second.returned.map((part) => (part.isCredit, part.amount.minor)), <(bool, int)>[
      (false, 20000),
      (true, 10000),
    ]);
    final order = await wal.getOrderById('ord-1');
    expect(order?.status, OrderStatus.partiallyRefunded);
    expect(order?.refundableRemainingMinor, const Money(10000, idr));
    expect((await refund(10001)).problem, ReversalProblem.notAllowed);
    await expectBalanced();
  });

  test('a refund with no bank answer is retried with the same request', () async {
    await sell(TenderType.qris, 40000);
    await closeShift();
    bank.answer = _noAnswer;
    expect((await refund(15000)).problem, ReversalProblem.bankUnconfirmed);
    expect(await reversals.getRefundsForOrder('ord-1'), isEmpty);

    bank.answer = _paid;
    final plan = await planner.plan('ord-1');
    expect(plan?.unansweredRefund?.amountMinor, const Money(15000, idr));
    expect((await refund(40000)).problem, isNull);
    expect(bank.refunds.toSet(), hasLength(1));
    expect((await wal.getOrderById('ord-1'))?.refundableRemainingMinor, const Money(25000, idr));
    expect(await wal.getOpenExceptions(), isEmpty);
    await expectBalanced();
  });

  test('a saved refund closes its open request when the app stopped in between', () async {
    await sell(TenderType.qris, 40000);
    await closeShift();
    bank.answer = _noAnswer;
    await refund(40000);
    final request = (await wal.getOpenExceptions()).single;
    bank.answer = _reversed;
    await refund(40000);
    await wal.saveExceptionEvent(request);
    expect(await wal.getOpenExceptions(), hasLength(1));
    expect(await planner.plan('ord-1'), isNull);
    expect(await wal.getOpenExceptions(), isEmpty);
  });

  test('a third refund to one card within an hour needs another check', () async {
    for (final id in <String>['ord-1', 'ord-2', 'ord-3']) {
      await sell(TenderType.edcCard, 10000, id: id);
    }
    await closeShift();
    Future<String?> reference(ReversalPart part) async => 'RRN-9';
    await refund(10000, askCardReference: reference);
    expect((await planner.plan('ord-3'))?.needsCardActivityCheck, isFalse);
    await refund(10000, id: 'ord-2', askCardReference: reference);
    expect((await planner.plan('ord-3'))?.needsCardActivityCheck, isTrue);
  });

  test('refunds count in the totals of the shift that pays them', () async {
    await sell(TenderType.cash, 50000);
    await closeShift();
    final before = clock.serverSyncedMs;
    await refund(20000);
    expect(await reversals.getRefundTotalsSince(before), <TenderType, Money>{
      TenderType.cash: const Money(20000, idr),
    });
    expect((await reversals.findSettledOrders('ord-1')).single.id, 'ord-1');
    expect(await reversals.findSettledOrders('nothing'), isEmpty);
    final cash = (await wal.getLedgerEntriesForOrder('ord-1'))
        .where((entry) => entry.accountCode == AccountCode.cash)
        .fold<int>(0, (sum, entry) => sum + entry.debitMinor.minor - entry.creditMinor.minor);
    expect(cash, 30000);
  });
}
