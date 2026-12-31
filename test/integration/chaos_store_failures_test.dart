import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/fsm/refund_void_guard.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_scope.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_closing.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals_loader.dart';
import 'package:pos/ports/receipt_printer_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/chaos_store.dart';

void main() {
  late ChaosStore store;

  setUp(() async => store = await ChaosStore.open());

  Future<PaymentLeg> sellByCard(int amountMinor) async {
    final bloc = store.startCard(amountMinor);
    await store.settle();
    await store.finishCard(bloc.state);
    await bloc.close();
    return (await store.wal.getLegsForOrder(store.coordinator.lastOrderId ?? '')).single;
  }

  Future<PrinterStatus> printLastReceipt({int printCount = 1}) => store.printer.printReceipt(
    ReceiptPrintRequest(
      orderId: store.coordinator.lastOrderId ?? '',
      receiptNumber: 'R-1',
      printCount: printCount,
      contentLines: const <String>['TOTAL 48000'],
    ),
  );

  for (final (id, status) in <(String, PrinterStatus)>[
    ('FM-06', PrinterStatus.paperOut),
    ('FM-07', PrinterStatus.lidOpen),
    ('FM-08', PrinterStatus.bluetoothTimeout),
  ]) {
    test('$id: printer problem ${status.name} keeps the sale and allows a reprint', () async {
      await sellByCard(48000);
      store.printer.setStatus(status);
      expect(await printLastReceipt(), status);
      expect((await store.orders()).single.status, OrderStatus.paid);

      await store.sellForCash(10000);
      expect(await store.bookedSales(), const Money(58000, idr));

      store.printer.setStatus(PrinterStatus.paperOk);
      expect(await printLastReceipt(printCount: 2), PrinterStatus.paperOk);
      expect(store.printer.capturedReceipts.single, contains('DUPLICATE'));
    });
  }

  Future<void> queueOffline(int index, int amountMinor, {int queuedAtMs = 0}) async {
    final split = await store.coordinator.buildPendingPayment(
      walRepository: store.wal,
      clock: store.clock,
      amountMinor: amountMinor,
      tenderType: TenderType.edcCard,
      idempotencyKey: 'offline-$index',
    );
    await store.wal.commitOrderAndLegs(
      order: split.order,
      lineItems: split.lineItems,
      legs: <PaymentLeg>[split.leg],
    );
    await store.wal.enqueueOfflineItem(
      OfflineQueueItem(
        id: 'queue-$index',
        paymentLegId: split.leg.id,
        payloadJson: '{}',
        maskedCardHash: 'card-$index',
        queuedAtMonotonicMs: queuedAtMs,
        ttlMs: 14400000,
        retryCount: 0,
        replayStatus: OfflineReplayStatus.queued,
      ),
    );
  }

  Future<void> checkOffline(int amountMinor, {int nowMs = 0}) => store.wal.assertOfflineEligible(
    amountMinor: Money(amountMinor, idr),
    maskedCardHash: 'card-new',
    ttlMs: PosInvariants.offlineQueueTtlMs,
    nowMonotonicMs: nowMs,
  );

  test('FM-10: the eleventh offline payment is refused', () async {
    for (var i = 0; i < 10; i++) {
      await checkOffline(10000);
      await queueOffline(i, 10000);
    }
    await expectLater(checkOffline(10000), throwsA(isA<OfflineCapExceededException>()));
  });

  test('FM-11: offline payments stop at the store limit', () async {
    for (var i = 0; i < 4; i++) {
      await checkOffline(500000);
      await queueOffline(i, 500000);
    }
    await expectLater(checkOffline(1), throwsA(isA<OfflineCapExceededException>()));
    await expectLater(checkOffline(500001), throwsA(isA<OfflineCapExceededException>()));
  });

  test('FM-12: an offline payment older than four hours no longer counts', () async {
    for (var i = 0; i < 10; i++) {
      await queueOffline(i, 10000);
    }
    await expectLater(
      checkOffline(10000, nowMs: PosInvariants.offlineQueueTtlMs - 1),
      throwsA(isA<OfflineCapExceededException>()),
    );
    await checkOffline(10000, nowMs: PosInvariants.offlineQueueTtlMs + 1);
  });

  test('FM-15: guessing PINs is slowed down and then stopped', () {
    final log = PinAttemptLog();
    var nowMs = 0;
    final notices = <NoticeCode?>[];
    for (var i = 0; i < 8; i++) {
      notices.add(
        log.check(PinAttemptScope.staff, nowMonotonicMs: nowMs, isCorrect: () => false)?.code,
      );
      nowMs += 300000;
    }
    expect(notices.take(3), everyElement(NoticeCode.pinAttemptFailed));
    expect(notices.skip(3).take(4), everyElement(NoticeCode.pinTryLater));
    expect(notices.last, NoticeCode.pinLockedOut);
    expect(
      log.check(PinAttemptScope.staff, nowMonotonicMs: nowMs, isCorrect: () => true)?.code,
      NoticeCode.pinLockedOut,
    );
  });

  test('FM-16: a sale in an open batch can be voided but not refunded', () async {
    final leg = await sellByCard(48000);
    final order = (await store.orders()).single;
    expect(RefundVoidGuard.validateVoid(shift: store.shift, leg: leg).isAllowed, isTrue);
    expect(
      RefundVoidGuard.validateRefund(
        shift: store.shift,
        leg: leg,
        order: order,
        refundAmountMinor: const Money(1000, idr),
      ).isAllowed,
      isFalse,
    );
  });

  test('FM-17: refunds never go above what the customer paid', () async {
    final leg = await sellByCard(48000);
    final version = (await store.orders()).single.version;
    Future<void> refund(int number, int amountMinor, int expectedVersion) {
      LedgerEntry entry(int line, AccountCode account, Money debit, Money credit) => LedgerEntry(
        id: 'refund-$number-$line',
        journalBatchId: 'refund-$number',
        orderId: leg.orderId,
        paymentLegId: leg.id,
        accountCode: account,
        debitMinor: debit,
        creditMinor: credit,
        entryType: LedgerEntryType.refund,
        entryHash: 'refund-hash-$number-$line',
        createdAtServerMs: 1,
      );
      final amount = Money(amountMinor, idr);
      return store.wal.applyRefundWithOcc(
        refund: RefundRecord(
          id: 'refund-$number',
          orderId: leg.orderId,
          paymentLegId: leg.id,
          idempotencyKey: 'refund-key-$number',
          amountMinor: amount,
          reasonCode: StructuredReasonCode.values.first,
          authorizedBySupervisorId: ChaosStore.supervisor.id,
          gatewayRefundRef: 'ref-$number',
          createdAtServerMs: 1,
        ),
        expectedVersion: expectedVersion,
        ledgerEntries: <LedgerEntry>[
          entry(1, AccountCode.grossSales, amount, zeroIdr),
          entry(2, AccountCode.merchantClearing, zeroIdr, amount),
        ],
      );
    }

    await refund(1, 40000, version);
    await expectLater(refund(2, 40000, version), throwsA(isA<ConcurrentRefundException>()));
    await expectLater(refund(3, 8001, version + 1), throwsA(isA<ConcurrentRefundException>()));
    await refund(4, 8000, version + 1);
    expect((await store.orders()).single.refundableRemainingMinor, zeroIdr);
    await store.bookedSales();
  });

  test('FM-18: selling while store data is syncing loses nothing', () async {
    await Future.wait(<Future<void>>[
      for (var i = 0; i < 20; i++) store.sellForCash(1000),
      for (var i = 0; i < 20; i++)
        seedStore(store.db, operators: <Operator>[ChaosStore.supervisor]),
    ]);
    expect(await store.orders(), hasLength(20));
    expect(await store.bookedSales(), const Money(20000, idr));
    await store.losePowerAndRestart();
    expect(await store.bookedSales(), const Money(20000, idr));
  });

  Future<EndOfDayClosing> closeWith(int countedMinor) async => EndOfDayClosing(
    totals: await EndOfDayTotalsLoader(
      walRepository: store.wal,
      edcDriver: store.edc,
      paymentGateway: store.gateway,
    ).load(store.shift),
    countedCash: Money(countedMinor, idr),
  );

  test('FM-19: End of Day sees a difference between register, terminal, and bank', () async {
    final leg = await sellByCard(48000);
    await store.sellForCash(10000);
    expect((await closeWith(10000)).netRailVarianceMinor, isNot(0));

    await store.letBankTakeMoneyFor(leg);
    expect((await closeWith(10000)).needsApproval, isFalse);
    expect((await closeWith(9000)).needsApproval, isTrue);

    store.faults.arm(ChaosFaultId.eodBatchCountMismatch);
    expect((await closeWith(10000)).needsApproval, isTrue);
  });
}
