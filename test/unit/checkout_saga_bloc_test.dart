import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/checkout_saga_status.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_event.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'support/store_money_fixtures.dart';

final class _FakeClock implements DualClock {
  @override
  int get monotonicMs => 50000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _InMemoryWal implements WalRepositoryPort {
  final Map<String, Order> orders = <String, Order>{};
  final Map<String, List<PaymentLeg>> legsByOrder = <String, List<PaymentLeg>>{};
  final List<LedgerEntry> ledger = <LedgerEntry>[];
  int updateLegCalls = 0;

  @override
  Future<void> markOrderPaid(Order order) async => orders[order.id] = order;

  @override
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) async {
    orders[order.id] = order;
    legsByOrder[order.id] = List<PaymentLeg>.of(legs);
  }

  @override
  Future<Order?> getOrderById(String orderId) async => orders[orderId];

  @override
  Future<List<PaymentLeg>> getPaidLegsInBatch(int batchNumber) async => const <PaymentLeg>[];

  @override
  Future<void> settleShift({
    required ShiftSession shift,
    required EodReconciliation reconciliation,
  }) async {}

  @override
  Future<List<PaymentLeg>> getLegsForOrder(String orderId) async =>
      List<PaymentLeg>.of(legsByOrder[orderId] ?? const <PaymentLeg>[]);

  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async {
    updateLegCalls++;
    final list = legsByOrder[leg.orderId] ?? <PaymentLeg>[];
    final idx = list.indexWhere((l) => l.id == leg.id);
    if (idx >= 0) {
      list[idx] = leg;
    } else {
      list.add(leg);
    }
    legsByOrder[leg.orderId] = list;
  }

  @override
  Future<void> appendLedgerBatch(List<LedgerEntry> entries) async => ledger.addAll(entries);

  @override
  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId) async =>
      ledger.where((e) => e.orderId == orderId).toList(growable: false);

  @override
  Future<void> applyRefundWithOcc({
    required RefundRecord refund,
    required int expectedVersion,
    required List<LedgerEntry> ledgerEntries,
  }) async {}
  @override
  Future<void> checkpointWalTruncate() async {}
  @override
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}
  @override
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() async =>
      const <CatalogItemCategory>[];

  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[];
  @override
  Future<List<Operator>> getActiveOperators() async => const <Operator>[];
  @override
  Future<int> getNextBatchNumber() async => 1;

  @override
  Future<ShiftSession?> getActiveShift() async => null;
  @override
  Future<void> cancelLockedOrder(Order order) async {}

  @override
  Future<List<String>> getOpenSplitOrderIds() async => const <String>[];

  @override
  Future<List<Order>> getCompletedOrders(String shiftId) async => const <Order>[];

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];
  @override
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) async => const OfflineCapSnapshot(
    queuedCount: 0,
    cumulativeExposureMinor: zeroIdr,
    cardAttemptsLastHour: 0,
  );
  @override
  Future<List<OfflineQueueItem>> getOfflineQueue() async => const <OfflineQueueItem>[];
  @override
  Future<List<ExceptionEvent>> getOpenExceptions() async => const <ExceptionEvent>[];
  @override
  Future<TerminalConfig?> getTerminalConfig() async => null;
  @override
  Future<List<PaymentLeg>> getUnresolvedLegs() async => const <PaymentLeg>[];
  @override
  Future<void> saveEodReconciliation(EodReconciliation reconciliation) async {}

  @override
  Future<EodReconciliation?> getLatestEodReconciliation() async => null;
  @override
  Future<void> saveExceptionEvent(ExceptionEvent event) async {}
  @override
  Future<void> saveShiftSession(ShiftSession shift) async {}
}

final class _FakeGateway implements PaymentGatewayPort {
  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) async =>
      const GatewayPaymentResult(
        state: PaymentLegState.paid,
        serverEventSeq: 10,
        gatewayIntentId: 'gw-auth-1',
        approvalCode: 'APP-001',
      );

  @override
  Future<GatewayPaymentResult> hold(GatewayPaymentRequest request) async =>
      const GatewayPaymentResult(
        state: PaymentLegState.held,
        serverEventSeq: 10,
        gatewayIntentId: 'gw-hold-1',
      );

  @override
  Future<GatewayPaymentResult> commitHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) async => const GatewayPaymentResult(
    state: PaymentLegState.paid,
    serverEventSeq: 20,
    approvalCode: 'APP-HOLD-COMMIT',
  );

  @override
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId) =>
      throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) => throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> refundPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required Money amountMinor,
    required String reasonCode,
  }) => throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> releaseHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) => throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) => throw UnimplementedError();
}

final class _FakeEdc implements EdcDriverPort {
  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) async* {
    yield const EdcFrame(phase: EdcTerminalPhase.authorizing, sanitizedMessage: 'Authorizing');
    yield const EdcFrame(
      phase: EdcTerminalPhase.approved,
      sanitizedMessage: 'Approved',
      approvalCode: 'EDC-888',
      maskedPan: '**** **** **** 4242',
    );
  }

  @override
  Future<void> cancelActiveSale() async {}
  @override
  Future<bool> checkConnection() async => true;
  @override
  Future<EdcBatchTotals> queryBatchTotals() => throw UnimplementedError();
  @override
  Future<void> dispose() async {}
}

void main() {
  test('single-leg cash capture writes balanced CoA ledger with tax and rounding', () async {
    final wal = _InMemoryWal();
    const order = Order(
      tax: idrTax,
      id: 'ord-cash-1',
      receiptNumber: 'INV-001',
      shiftId: 'shift-1',
      operatorId: 'op-1',
      subtotalMinor: Money(100000, idr),
      discountMode: DiscountMode.none,
      discountMinor: zeroIdr,
      netTaxableMinor: Money(100000, idr),
      taxMinor: Money(11000, idr),
      cashRoundingMinor: Money(25, idr),
      mdrMinor: zeroIdr,
      totalMinor: Money(111025, idr),
      refundableRemainingMinor: Money(111025, idr),
      status: OrderStatus.locked,
      version: 1,
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    );
    const leg = PaymentLeg(
      id: 'leg-cash-1',
      orderId: 'ord-cash-1',
      legIndex: 0,
      idempotencyKey: 'idem-cash-1',
      tenderType: TenderType.cash,
      amountMinor: Money(111025, idr),
      fsmState: PaymentLegState.initiated,
      fsmRank: 0,
      serverEventSeq: 0,
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    );
    await wal.commitOrderAndLegs(
      order: order,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[leg],
    );

    final bloc = CheckoutSagaBloc(
      cashRoundingStep: idrStoreMoney.cashRoundingStep,
      walRepository: wal,
      paymentGateway: _FakeGateway(),
      edcDriver: _FakeEdc(),
      dualClock: _FakeClock(),
    )..add(const CheckoutSagaLoaded(orderId: 'ord-cash-1'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    bloc.add(const CheckoutSagaStarted());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(bloc.state.status, CheckoutSagaStatus.completed);
    expect(bloc.state.order?.status, OrderStatus.paid);
    expect(bloc.state.isFullyPaid, isTrue);

    final verification = LedgerJournalEngine.verifyLedger(currency: idr, wal.ledger);
    expect(verification.isValid, isTrue);
    expect(wal.ledger.any((e) => e.accountCode == AccountCode.cash), isTrue);
    expect(wal.ledger.any((e) => e.accountCode == AccountCode.taxPayable), isTrue);
    expect(wal.ledger.any((e) => e.accountCode == AccountCode.roundingAdj), isTrue);

    await bloc.close();
  });

  test(
    'multi-leg split-tender reserves 180s hold, commits on final leg PAID, and rejects FM-03 regressive event',
    () async {
      final wal = _InMemoryWal();
      const order = Order(
        tax: idrTax,
        id: 'ord-split-1',
        receiptNumber: 'INV-002',
        shiftId: 'shift-1',
        operatorId: 'op-1',
        subtotalMinor: Money(100000, idr),
        discountMode: DiscountMode.none,
        discountMinor: zeroIdr,
        netTaxableMinor: Money(100000, idr),
        taxMinor: Money(11000, idr),
        cashRoundingMinor: zeroIdr,
        mdrMinor: Money(700, idr),
        totalMinor: Money(111000, idr),
        refundableRemainingMinor: Money(111000, idr),
        status: OrderStatus.locked,
        version: 1,
        createdAtServerMs: 1735000000000,
        updatedAtServerMs: 1735000000000,
      );
      const leg1 = PaymentLeg(
        id: 'leg-held-1',
        orderId: 'ord-split-1',
        legIndex: 0,
        idempotencyKey: 'idem-held-1',
        tenderType: TenderType.edcCard,
        amountMinor: Money(51000, idr),
        fsmState: PaymentLegState.initiated,
        fsmRank: 0,
        serverEventSeq: 0,
        createdAtServerMs: 1735000000000,
        updatedAtServerMs: 1735000000000,
      );
      const leg2 = PaymentLeg(
        id: 'leg-card-2',
        orderId: 'ord-split-1',
        legIndex: 1,
        idempotencyKey: 'idem-card-2',
        tenderType: TenderType.edcCard,
        amountMinor: Money(60000, idr),
        fsmState: PaymentLegState.initiated,
        fsmRank: 0,
        serverEventSeq: 0,
        createdAtServerMs: 1735000000000,
        updatedAtServerMs: 1735000000000,
      );
      await wal.commitOrderAndLegs(
        order: order,
        lineItems: const <OrderLineItem>[],
        legs: <PaymentLeg>[leg1, leg2],
      );

      final bloc = CheckoutSagaBloc(
        cashRoundingStep: idrStoreMoney.cashRoundingStep,
        walRepository: wal,
        paymentGateway: _FakeGateway(),
        edcDriver: _FakeEdc(),
        dualClock: _FakeClock(),
      )..add(const CheckoutSagaLoaded(orderId: 'ord-split-1'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      bloc.add(const CheckoutSagaStarted());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(bloc.state.status, CheckoutSagaStatus.completed);
      expect(bloc.state.order?.status, OrderStatus.paid);
      expect(bloc.state.legs.first.expiresAtMonotonicMs, 50000 + CheckoutSagaBloc.holdLeaseTtlMs);

      final verification = LedgerJournalEngine.verifyLedger(currency: idr, wal.ledger);
      expect(verification.isValid, isTrue);
      expect(wal.ledger.any((e) => e.accountCode == AccountCode.walletEscrow), isTrue);
      expect(wal.ledger.any((e) => e.accountCode == AccountCode.unsettledHold), isTrue);
      expect(wal.ledger.any((e) => e.accountCode == AccountCode.mdrExpense), isTrue);

      final callsBefore = wal.updateLegCalls;
      bloc.add(
        const CheckoutSagaExternalEventReceived(
          paymentLegId: 'leg-held-1',
          incomingState: PaymentLegState.inFlight,
          serverEventSeq: 99,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.rejectedEventCount, 1);
      expect(wal.updateLegCalls, callsBefore);
      expect(bloc.state.legs.first.fsmState, PaymentLegState.paid);

      await bloc.close();
    },
  );
}
