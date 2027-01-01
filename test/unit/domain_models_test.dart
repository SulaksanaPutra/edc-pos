import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/catalog_item.dart';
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
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('Domain enums', () {
    test('PaymentLegState exposes canonical ranks and terminal flags', () {
      expect(PaymentLegState.initiated.rank, equals(0));
      expect(PaymentLegState.inFlight.rank, equals(10));
      expect(PaymentLegState.held.rank, equals(20));
      expect(PaymentLegState.unknownTimeout.rank, equals(20));
      expect(PaymentLegState.compensating.rank, equals(40));
      expect(PaymentLegState.paid.rank, equals(50));
      expect(PaymentLegState.settled.isTerminal, isTrue);
      expect(PaymentLegState.reversed.isTerminal, isTrue);
      expect(PaymentLegState.failed.isTerminal, isTrue);
      expect(PaymentLegState.expired.isTerminal, isTrue);
      expect(PaymentLegState.paid.isTerminal, isFalse);
    });

    test('AccountCode defines the canonical 9-account Chart of Accounts', () {
      expect(AccountCode.values.length, equals(9));
      expect(AccountCode.customerDeposits.wireValue, equals('2030-CUSTOMER_DEPOSITS'));
      expect(AccountCode.cash.wireValue, equals('1010-CASH'));
      expect(AccountCode.roundingAdj.wireValue, equals('5020-ROUNDING_ADJ'));
      expect(AccountCode.fromWireValue('2010-TAX_PAYABLE'), equals(AccountCode.taxPayable));
    });

    test('TenderType restricts offline eligibility to cash and edcCard', () {
      expect(TenderType.cash.isOfflineEligible, isTrue);
      expect(TenderType.edcCard.isOfflineEligible, isTrue);
      expect(TenderType.qris.isOfflineEligible, isFalse);
      expect(TenderType.virtualAccount.isOfflineEligible, isFalse);
    });
  });

  group('Domain entity equality and JSON round-trip', () {
    test('TerminalConfig, Operator, CatalogItem round-trip cleanly', () {
      const config = TerminalConfig(
        moneySettings: idrStoreMoney,
        terminalId: 'AGT-9942',
        storeName: 'Dummy Store',
        branchCode: '#104',
        registerLabel: 'Reg 01',
        defaultFloatMinor: Money(1500000, idr),
      );
      const op = Operator(
        id: 'op-1',
        displayName: 'Sarah Kusuma',
        shortName: 'Sarah K.',
        role: OperatorRole.staff,
        pinHash: 'salted-hash',
      );
      const item = CatalogItem(
        id: 'cat-1',
        sku: 'BEV-001',
        name: 'Iced Coffee',
        categoryId: 'cat-bev',
        categoryName: 'Beverages',
        unitPriceMinor: Money(28000, idr),
      );
      expect(TerminalConfig.fromJson(config.toJson()), equals(config));
      expect(Operator.fromJson(op.toJson()), equals(op));
      expect(CatalogItem.fromJson(item.toJson(), idr), equals(item));
    });

    test('ShiftSession, Order, OrderLineItem round-trip cleanly', () {
      const shift = ShiftSession(
        id: 'shift-1',
        terminalId: 'AGT-9942',
        batchNumber: 402,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-1',
        activeOperatorId: 'op-1',
        openingFloatMinor: Money(1500000, idr),
        status: ShiftStatus.open,
        openedAtServerMs: 1735000000000,
        openedAtMonotonicMs: 0,
      );
      const order = Order(
        tax: idrTax,
        id: 'ord-1',
        receiptNumber: '#202612014092',
        shiftId: 'shift-1',
        operatorId: 'op-1',
        subtotalMinor: Money(100000, idr),
        discountMode: DiscountMode.member10,
        discountMinor: Money(10000, idr),
        netTaxableMinor: Money(90000, idr),
        taxMinor: Money(9900, idr),
        cashRoundingMinor: zeroIdr,
        mdrMinor: Money(1499, idr),
        totalMinor: Money(99900, idr),
        refundableRemainingMinor: Money(99900, idr),
        status: OrderStatus.paid,
        version: 1,
        createdAtServerMs: 1735000001000,
        updatedAtServerMs: 1735000002000,
      );
      const line = OrderLineItem(
        id: 'line-1',
        orderId: 'ord-1',
        catalogItemId: 'cat-1',
        sku: 'BEV-001',
        name: 'Iced Coffee',
        unitPriceMinor: Money(50000, idr),
        quantity: 2,
        lineTotalMinor: Money(100000, idr),
      );
      expect(ShiftSession.fromJson(shift.toJson(), idr), equals(shift));
      expect(Order.fromJson(order.toJson(), idr), equals(order));
      expect(OrderLineItem.fromJson(line.toJson(), idr), equals(line));
    });

    test('PaymentLeg, LedgerEntry, RefundRecord round-trip cleanly', () {
      const leg = PaymentLeg(
        id: 'leg-1',
        orderId: 'ord-1',
        legIndex: 0,
        idempotencyKey: '01940000-0000-7000-8000-000000000001',
        tenderType: TenderType.edcCard,
        amountMinor: Money(99900, idr),
        fsmState: PaymentLegState.paid,
        fsmRank: 50,
        serverEventSeq: 3,
        maskedPan: '481111******1114',
        createdAtServerMs: 1735000001000,
        updatedAtServerMs: 1735000002000,
      );
      const entry = LedgerEntry(
        id: 'le-1',
        journalBatchId: 'jb-1',
        orderId: 'ord-1',
        paymentLegId: 'leg-1',
        accountCode: AccountCode.merchantClearing,
        debitMinor: Money(99900, idr),
        creditMinor: zeroIdr,
        entryType: LedgerEntryType.capture,
        entryHash: 'abc123',
        createdAtServerMs: 1735000002000,
      );
      const refund = RefundRecord(
        id: 'ref-1',
        orderId: 'ord-1',
        paymentLegId: 'leg-1',
        idempotencyKey: '01940000-0000-7000-8000-000000000002',
        amountMinor: Money(25000, idr),
        reasonCode: StructuredReasonCode.defectiveProduct,
        authorizedBySupervisorId: 'sup-1',
        gatewayRefundRef: 'GW-REF-1',
        createdAtServerMs: 1735000005000,
      );
      expect(PaymentLeg.fromJson(leg.toJson(), idr), equals(leg));
      expect(LedgerEntry.fromJson(entry.toJson(), idr), equals(entry));
      expect(RefundRecord.fromJson(refund.toJson(), idr), equals(refund));
    });

    test('OfflineQueue, ExceptionEvent, EodReconciliation round-trip', () {
      const offline = OfflineQueueItem(
        id: 'off-1',
        paymentLegId: 'leg-1',
        payloadJson: '{}',
        queuedAtMonotonicMs: 1000,
        ttlMs: 14400000,
        retryCount: 0,
        replayStatus: OfflineReplayStatus.queued,
      );
      const event = ExceptionEvent(
        id: 'exc-1',
        type: ExceptionType.lateQris,
        orderId: 'ord-1',
        paymentLegId: 'leg-1',
        gatewayRef: 'QR-999',
        amountMinor: Money(99900, idr),
        status: ExceptionStatus.open,
        createdAtServerMs: 1735000009000,
      );
      const eod = EodReconciliation(
        id: 'eod-1',
        shiftId: 'shift-1',
        batchNumber: 402,
        cardWalTotalMinor: Money(99900, idr),
        cardEdcTotalMinor: Money(99900, idr),
        cardAcquirerTotalMinor: Money(99900, idr),
        cardVarianceMinor: zeroIdr,
        qrisWalletWalTotalMinor: zeroIdr,
        qrisWalletAcquirerTotalMinor: zeroIdr,
        qrisWalletVarianceMinor: zeroIdr,
        expectedCashMinor: Money(1500000, idr),
        countedCashMinor: Money(1500000, idr),
        cashVarianceMinor: zeroIdr,
        overrideReasonCode: StructuredReasonCode.eodVarianceApproved,
        approvedBySupervisorId: 'sup-1',
        auditPackHash: 'hash-1',
        closedAtServerMs: 1735000099000,
      );
      expect(OfflineQueueItem.fromJson(offline.toJson()), equals(offline));
      expect(ExceptionEvent.fromJson(event.toJson(), idr), equals(event));
      expect(EodReconciliation.fromJson(eod.toJson(), idr), equals(eod));
    });
  });
}
