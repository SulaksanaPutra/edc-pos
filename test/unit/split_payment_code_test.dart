import 'dart:async';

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
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_leg_executor.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/application/qris_expiry_guard.dart';
import 'package:pos/features/payment_execution/application/split_payment_closer.dart';
import 'package:pos/features/payment_execution/application/split_payment_closure.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

final class _Bank extends Fake implements PaymentGatewayPort {
  PaymentLegState code = PaymentLegState.inFlight;
  Completer<void>? codeDelay;
  bool givesCode = true;
  bool isCancelReachable = true;
  bool isPaidDuringCancel = false;
  int authorizeCount = 0;
  int checkCount = 0;
  int cancelCount = 0;

  GatewayPaymentResult get _result => GatewayPaymentResult(
    state: code,
    serverEventSeq: 5,
    gatewayIntentId: 'code-1',
    qrPayload: givesCode ? 'QR-1' : null,
    vaNumber: givesCode ? 'VA-1' : null,
    vaBank: 'BCA',
    approvalCode: code == PaymentLegState.paid ? 'APPR-1' : null,
  );

  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) async {
    authorizeCount++;
    await codeDelay?.future;
    return _result;
  }

  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async {
    checkCount++;
    return _result;
  }

  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) async {
    cancelCount++;
    if (isPaidDuringCancel) {
      code = PaymentLegState.paid;
      return const GatewayPaymentResult(state: PaymentLegState.failed, serverEventSeq: 0);
    }
    if (!isCancelReachable) {
      return const GatewayPaymentResult(state: PaymentLegState.unknownTimeout, serverEventSeq: 0);
    }
    code = PaymentLegState.reversed;
    return _result;
  }
}

final class _Terminal extends Fake implements EdcDriverPort {
  int saleCount = 0;
  int cancelCount = 0;
  Completer<void>? cardDelay;

  @override
  Future<void> cancelActiveSale() async => cancelCount++;

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) async* {
    saleCount++;
    await cardDelay?.future;
    yield const EdcFrame(
      phase: EdcTerminalPhase.approved,
      sanitizedMessage: 'Approved',
      approvalCode: 'CARD-1',
    );
  }
}

const Money _share = Money(10000, idr);

void main() {
  late PosDatabase db;
  late WalDao wal;
  late FakeDualClock clock;
  late _Bank bank;
  late _Terminal terminal;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    wal = WalDao(db);
    clock = FakeDualClock();
    bank = _Bank();
    terminal = _Terminal();
    await seedStore(
      db,
      operators: const <Operator>[
        Operator(
          id: 'op-1',
          displayName: 'Cashier',
          shortName: 'Cashier',
          role: OperatorRole.staff,
          pinHash: 'hash',
        ),
      ],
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

  Future<void> wait() => Future<void>.delayed(const Duration(milliseconds: 60));

  Future<CheckoutSagaBloc> start(
    List<TenderType> tenders, {
    Duration tick = const Duration(milliseconds: 5),
  }) async {
    final total = Money(_share.minor * tenders.length, idr);
    await wal.commitOrderAndLegs(
      order: Order(
        id: 'ord-1',
        receiptNumber: '#ord-1',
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
      ),
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[
        for (final (index, tender) in tenders.indexed)
          PaymentLeg(
            id: 'leg-$index',
            orderId: 'ord-1',
            legIndex: index,
            idempotencyKey: 'key-$index',
            tenderType: tender,
            amountMinor: _share,
            fsmState: PaymentLegState.initiated,
            fsmRank: PaymentLegState.initiated.rank,
            serverEventSeq: 0,
            createdAtServerMs: 1,
            updatedAtServerMs: 1,
          ),
      ],
    );
    final bloc = CheckoutSagaBloc(
      walRepository: wal,
      paymentGateway: bank,
      edcDriver: terminal,
      dualClock: clock,
      cashRoundingStep: idrStoreMoney.cashRoundingStep,
      legExecutor: CheckoutSagaLegExecutor(
        walRepository: wal,
        paymentGateway: bank,
        edcDriver: terminal,
        dualClock: clock,
        codeTickInterval: tick,
      ),
    )..add(const CheckoutSagaLoaded(orderId: 'ord-1'));
    addTearDown(bloc.close);
    await wait();
    bloc.add(const CheckoutSagaStarted());
    await wait();
    return bloc;
  }

  Future<List<PaymentLegState>> legStates() async =>
      (await wal.getLegsForOrder('ord-1')).map((leg) => leg.fsmState).toList();

  Future<OrderStatus?> orderStatus() async => (await wal.getOrderById('ord-1'))?.status;

  Future<SplitPaymentClosure> closeSplit() => SplitPaymentCloser(
    walRepository: wal,
    paymentGateway: bank,
    dualClock: clock,
    cashRoundingStep: idrStoreMoney.cashRoundingStep,
  ).close('ord-1');

  Future<void> expectPaidOnce(CheckoutSagaBloc bloc) async {
    expect(bloc.state.status, CheckoutSagaStatus.completed);
    expect(bloc.state.paymentCode, isNull);
    expect(bank.authorizeCount, 1);
    expect(await legStates(), everyElement(PaymentLegState.paid));
    expect(await orderStatus(), OrderStatus.paid);
    final ledger = await wal.getLedgerEntriesForOrder('ord-1');
    expect(LedgerJournalEngine.verifyLedger(ledger, currency: idr).isValid, isTrue);
  }

  for (final first in TenderType.values) {
    for (final second in TenderType.values) {
      test('${first.wireValue} then ${second.wireValue} collects each part for real', () async {
        bank.code = PaymentLegState.paid;
        final tenders = <TenderType>[first, second];
        final bloc = await start(tenders);
        expect(bloc.state.status, CheckoutSagaStatus.completed);
        expect(
          terminal.saleCount,
          tenders.where((tender) => tender == TenderType.edcCard).length,
          reason: 'every card part must be charged on the card terminal',
        );
        expect(
          bank.authorizeCount,
          tenders
              .where((tender) => tender != TenderType.edcCard && tender != TenderType.cash)
              .length,
        );
        expect(await legStates(), everyElement(PaymentLegState.paid));
        final ledger = await wal.getLedgerEntriesForOrder('ord-1');
        expect(LedgerJournalEngine.verifyLedger(ledger, currency: idr).isValid, isTrue);
      });
    }
  }

  for (final (tender, value) in const <(TenderType, String)>[
    (TenderType.qris, 'QR-1'),
    (TenderType.virtualAccount, 'VA-1'),
  ]) {
    for (final other in const <TenderType>[TenderType.cash, TenderType.edcCard]) {
      test('${tender.wireValue} before ${other.wireValue} waits for the customer', () async {
        final bloc = await start(<TenderType>[tender, other]);
        expect(bloc.state.paymentCode?.value, value);
        expect(await legStates(), [PaymentLegState.inFlight, PaymentLegState.initiated]);
        expect(terminal.saleCount, 0);

        bank.code = PaymentLegState.paid;
        await wait();
        await expectPaidOnce(bloc);
        expect(terminal.saleCount, other == TenderType.edcCard ? 1 : 0);
      });
    }

    test('${tender.wireValue} as the last payment is shown and finishes the split', () async {
      final bloc = await start(<TenderType>[TenderType.cash, tender]);
      final code = bloc.state.paymentCode;
      expect(code?.value, value);
      expect(code?.tenderType, tender);
      expect(code?.amount, _share);
      expect((await wal.getLegsForOrder('ord-1')).last.gatewayIntentId, 'code-1');

      bank.code = PaymentLegState.paid;
      await wait();
      await expectPaidOnce(bloc);
      expect((await wal.getLegsForOrder('ord-1')).last.approvalCode, 'APPR-1');
    });
  }

  test('cancelling the code cancels it at the bank and flags the cash already taken', () async {
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.qris]);
    bloc.add(const CheckoutSagaPaymentCancelled());
    await wait();
    expect(bank.cancelCount, 1);
    expect(bloc.state.paymentCode, isNull);
    expect(bloc.state.errorMessage?.code, NoticeCode.splitPaymentFailed);
    expect(await legStates(), [PaymentLegState.paid, PaymentLegState.failed]);

    expect(await closeSplit(), SplitPaymentClosure.cancelled);
    final review = (await wal.getOpenExceptions()).single;
    expect(review.type, ExceptionType.chargedAfterCancel);
    expect(review.paymentLegId, 'leg-0');
  });

  test('a code nobody paid in time is cancelled at the bank', () async {
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.qris]);
    clock.advanceMs(QrisExpiryGuard.qrTtlMs);
    await wait();
    expect(bank.cancelCount, 1);
    expect(bloc.state.errorMessage?.code, NoticeCode.splitPaymentFailed);
  });

  test('a customer who pays while the cashier cancels is not lost', () async {
    bank.isPaidDuringCancel = true;
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.qris]);
    bloc.add(const CheckoutSagaPaymentCancelled());
    await wait();
    await expectPaidOnce(bloc);
  });

  test('a cancel the bank never confirmed stays open for the payment check', () async {
    bank.isCancelReachable = false;
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.qris]);
    bloc.add(const CheckoutSagaPaymentCancelled());
    await wait();
    expect(bloc.state.errorMessage?.code, NoticeCode.splitPaymentUnconfirmed);
    expect(bloc.state.canStart, isFalse);
    expect((await wal.getUnresolvedLegs()).single.id, 'leg-1');
    expect(await closeSplit(), SplitPaymentClosure.unconfirmed);
  });

  test('closing the screen cancels the code', () async {
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.qris]);
    await bloc.close();
    await wait();
    expect(bank.cancelCount, 1);
    expect(await legStates(), [PaymentLegState.paid, PaymentLegState.failed]);
  });

  test('a code that arrives after the screen closed is cancelled too', () async {
    final delay = bank.codeDelay = Completer<void>();
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.qris]);
    await bloc.close();
    delay.complete();
    await wait();
    expect(bank.cancelCount, 1);
    expect(await legStates(), [PaymentLegState.paid, PaymentLegState.failed]);
  });

  for (final (moment, act) in <(String, Future<void> Function(CheckoutSagaBloc))>[
    ('closing the screen', (bloc) => bloc.close()),
    ('cancelling', (bloc) async => bloc.add(const CheckoutSagaPaymentCancelled())),
  ]) {
    test('$moment cancels a card sale still waiting on the terminal', () async {
      final delay = terminal.cardDelay = Completer<void>();
      addTearDown(delay.complete);
      final bloc = await start(const <TenderType>[TenderType.cash, TenderType.edcCard]);
      await act(bloc);
      await wait();
      expect(terminal.cancelCount, 1);
    });
  }

  test('closing after the card sale ended does not touch the terminal', () async {
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.edcCard]);
    await bloc.close();
    expect(terminal.cancelCount, 0);
  });

  test('an answer without a code is cancelled instead of shown', () async {
    bank.givesCode = false;
    final bloc = await start(const <TenderType>[TenderType.cash, TenderType.qris]);
    expect(bank.cancelCount, 1);
    expect(bloc.state.errorMessage?.code, NoticeCode.splitPaymentFailed);
  });

  test('the cashier can check at once, then must wait a moment', () async {
    final bloc = await start(const <TenderType>[
      TenderType.cash,
      TenderType.qris,
    ], tick: const Duration(seconds: 30));
    expect(bank.checkCount, 0);
    bloc.add(const CheckoutSagaCodeCheckRequested());
    await wait();
    expect(bank.checkCount, 1);
    expect(bloc.state.paymentCode?.canCheckStatus, isFalse);
    bloc.add(const CheckoutSagaCodeCheckRequested());
    await wait();
    expect(bank.checkCount, 1);
  });
}
