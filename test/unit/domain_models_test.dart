import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/eod_reconciliation.dart';
import 'package:aegistill_mpos/domain/entities/exception_event.dart';
import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/offline_queue_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/refund_record.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/exception_status.dart';
import 'package:aegistill_mpos/domain/enums/exception_type.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:aegistill_mpos/domain/enums/offline_replay_status.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:flutter_test/flutter_test.dart';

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

    test('AccountCode defines canonical 8-account Chart of Accounts', () {
      expect(AccountCode.values.length, equals(8));
      expect(AccountCode.cash.code, equals('1010-CASH'));
      expect(AccountCode.roundingAdj.code, equals('5020-ROUNDING_ADJ'));
      expect(AccountCode.fromCode('2010-TAX_PAYABLE'), equals(AccountCode.taxPayable));
    });

    test('TenderType restricts offline eligibility to cash and edcCard', () {
      expect(TenderType.cash.isOfflineEligible, isTrue);
      expect(TenderType.edcCard.isOfflineEligible, isTrue);
      expect(TenderType.qris.isOfflineEligible, isFalse);
      expect(TenderType.ewallet.isOfflineEligible, isFalse);
      expect(TenderType.loyaltyWallet.isOfflineEligible, isFalse);
    });
  });

  group('Domain entity equality and JSON round-trip', () {
    test('TerminalConfig, Operator, CatalogItem round-trip cleanly', () {
      const config = TerminalConfig(
        terminalId: 'AGT-9942',
        storeName: 'Kala Roastery',
        branchCode: '#104',
        registerLabel: 'Reg 01',
        defaultFloatMinor: 1500000,
      );
      const op = Operator(
        id: 'op-1',
        displayName: 'Sarah Kusuma',
        shortName: 'Sarah K.',
        role: OperatorRole.cashier,
        pinHash: 'salted-hash',
      );
      const item = CatalogItem(
        id: 'cat-1',
        sku: 'BEV-001',
        name: 'Kopi Susu Kala',
        category: CatalogCategory.bev,
        unitPriceMinor: 28000,
      );
      expect(TerminalConfig.fromJson(config.toJson()), equals(config));
      expect(Operator.fromJson(op.toJson()), equals(op));
      expect(CatalogItem.fromJson(item.toJson()), equals(item));
    });

    test('ShiftSession, Order, OrderLineItem round-trip cleanly', () {
      const shift = ShiftSession(
        id: 'shift-1',
        terminalId: 'AGT-9942',
        batchNumber: 402,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-1',
        activeOperatorId: 'op-1',
        openingFloatMinor: 1500000,
        status: ShiftStatus.open,
        openedAtServerMs: 1735000000000,
        openedAtMonotonicMs: 0,
      );
      const order = Order(
        id: 'ord-1',
        receiptNumber: '#ORD-4092',
        shiftId: 'shift-1',
        operatorId: 'op-1',
        subtotalMinor: 100000,
        discountMode: DiscountMode.member10,
        discountMinor: 10000,
        netTaxableMinor: 90000,
        taxMinor: 9900,
        cashRoundingMinor: 0,
        mdrMinor: 1499,
        totalMinor: 99900,
        refundableRemainingMinor: 99900,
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
        name: 'Kopi Susu Kala',
        unitPriceMinor: 50000,
        quantity: 2,
        lineTotalMinor: 100000,
      );
      expect(ShiftSession.fromJson(shift.toJson()), equals(shift));
      expect(Order.fromJson(order.toJson()), equals(order));
      expect(OrderLineItem.fromJson(line.toJson()), equals(line));
    });

    test('PaymentLeg, LedgerEntry, RefundRecord round-trip cleanly', () {
      const leg = PaymentLeg(
        id: 'leg-1',
        orderId: 'ord-1',
        legIndex: 0,
        idempotencyKey: '01940000-0000-7000-8000-000000000001',
        tenderType: TenderType.edcCard,
        amountMinor: 99900,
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
        debitMinor: 99900,
        creditMinor: 0,
        entryType: LedgerEntryType.capture,
        entryHash: 'abc123',
        createdAtServerMs: 1735000002000,
      );
      const refund = RefundRecord(
        id: 'ref-1',
        orderId: 'ord-1',
        paymentLegId: 'leg-1',
        idempotencyKey: '01940000-0000-7000-8000-000000000002',
        amountMinor: 25000,
        reasonCode: StructuredReasonCode.defectiveProduct,
        authorizedBySupervisorId: 'sup-1',
        gatewayRefundRef: 'GW-REF-1',
        createdAtServerMs: 1735000005000,
      );
      expect(PaymentLeg.fromJson(leg.toJson()), equals(leg));
      expect(LedgerEntry.fromJson(entry.toJson()), equals(entry));
      expect(RefundRecord.fromJson(refund.toJson()), equals(refund));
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
        amountMinor: 99900,
        status: ExceptionStatus.open,
        createdAtServerMs: 1735000009000,
      );
      const eod = EodReconciliation(
        id: 'eod-1',
        shiftId: 'shift-1',
        batchNumber: 402,
        cardWalTotalMinor: 99900,
        cardEdcTotalMinor: 99900,
        cardAcquirerTotalMinor: 99900,
        cardVarianceMinor: 0,
        qrisWalletWalTotalMinor: 0,
        qrisWalletAcquirerTotalMinor: 0,
        qrisWalletVarianceMinor: 0,
        expectedCashMinor: 1500000,
        countedCashMinor: 1500000,
        cashVarianceMinor: 0,
        overrideReasonCode: StructuredReasonCode.eodVarianceApproved,
        approvedBySupervisorId: 'sup-1',
        auditPackHash: 'hash-1',
        closedAtServerMs: 1735000099000,
      );
      expect(OfflineQueueItem.fromJson(offline.toJson()), equals(offline));
      expect(ExceptionEvent.fromJson(event.toJson()), equals(event));
      expect(EodReconciliation.fromJson(eod.toJson()), equals(eod));
    });
  });
}
