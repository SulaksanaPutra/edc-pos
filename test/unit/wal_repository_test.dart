import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/kala_roastery_seed.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_exceptions.dart';
import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/refund_record.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/account_code.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/ledger_entry_type.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WalRepositoryImpl & KalaRoasterySeed', () {
    test('seeds Kala Roastery idempotently and enforces single active shift', () async {
      final db = AegisDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalRepositoryImpl(db);

      await KalaRoasterySeed.seedIfAbsent(repo.dao);
      await KalaRoasterySeed.seedIfAbsent(repo.dao);

      final config = await repo.getTerminalConfig();
      expect(config?.storeName, 'Kala Roastery');
      expect((await repo.getActiveOperators()).length, 2);
      expect((await repo.getActiveCatalogItems()).length, 10);

      await repo.saveShiftSession(
        const ShiftSession(
          id: 'shift-a',
          terminalId: 'POS-KALA-01',
          batchNumber: 1,
          batchStatus: BatchStatus.open,
          ownerOperatorId: 'op-cashier-01',
          activeOperatorId: 'op-cashier-01',
          openingFloatMinor: 1500000,
          status: ShiftStatus.open,
          openedAtServerMs: 1700000000000,
          openedAtMonotonicMs: 1000,
        ),
      );

      await expectLater(
        () => repo.saveShiftSession(
          const ShiftSession(
            id: 'shift-b',
            terminalId: 'POS-KALA-01',
            batchNumber: 2,
            batchStatus: BatchStatus.open,
            ownerOperatorId: 'op-cashier-01',
            activeOperatorId: 'op-cashier-01',
            openingFloatMinor: 1500000,
            status: ShiftStatus.open,
            openedAtServerMs: 1700000001000,
            openedAtMonotonicMs: 2000,
          ),
        ),
        throwsA(isA<SingleActiveShiftException>()),
      );
    });

    test('commits order + legs atomically and enforces OCC refund version guard', () async {
      final db = AegisDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalRepositoryImpl(db);

      await KalaRoasterySeed.seedIfAbsent(repo.dao);
      await repo.saveShiftSession(
        const ShiftSession(
          id: 'shift-1',
          terminalId: 'POS-KALA-01',
          batchNumber: 1,
          batchStatus: BatchStatus.open,
          ownerOperatorId: 'op-cashier-01',
          activeOperatorId: 'op-cashier-01',
          openingFloatMinor: 1500000,
          status: ShiftStatus.open,
          openedAtServerMs: 1700000000000,
          openedAtMonotonicMs: 1000,
        ),
      );

      await repo.commitOrderAndLegs(
        order: const Order(
          id: 'ord-1',
          receiptNumber: 'RCP-001',
          shiftId: 'shift-1',
          operatorId: 'op-cashier-01',
          subtotalMinor: 100000,
          discountMode: DiscountMode.none,
          discountMinor: 0,
          netTaxableMinor: 100000,
          taxMinor: 0,
          cashRoundingMinor: 0,
          mdrMinor: 0,
          totalMinor: 100000,
          refundableRemainingMinor: 100000,
          status: OrderStatus.paid,
          version: 1,
          createdAtServerMs: 1700000000100,
          updatedAtServerMs: 1700000000100,
        ),
        lineItems: const <OrderLineItem>[
          OrderLineItem(
            id: 'li-1',
            orderId: 'ord-1',
            catalogItemId: 'cat-bev-01',
            sku: 'BEV-ESP',
            name: 'Double Espresso',
            unitPriceMinor: 50000,
            quantity: 2,
            lineTotalMinor: 100000,
          ),
        ],
        legs: const <PaymentLeg>[
          PaymentLeg(
            id: 'leg-1',
            orderId: 'ord-1',
            legIndex: 0,
            idempotencyKey: 'idem-1',
            tenderType: TenderType.edcCard,
            amountMinor: 100000,
            fsmState: PaymentLegState.inFlight,
            fsmRank: 1,
            serverEventSeq: 1,
            createdAtServerMs: 1700000000100,
            updatedAtServerMs: 1700000000100,
          ),
        ],
      );

      expect((await repo.getUnresolvedLegs()).length, 1);

      final refundEntries = <LedgerEntry>[
        const LedgerEntry(
          id: 'le-r1',
          journalBatchId: 'jb-r1',
          orderId: 'ord-1',
          paymentLegId: 'leg-1',
          accountCode: AccountCode.grossSales,
          debitMinor: 40000,
          creditMinor: 0,
          entryType: LedgerEntryType.refund,
          entryHash: 'hash-1',
          createdAtServerMs: 1700000000500,
        ),
        const LedgerEntry(
          id: 'le-r2',
          journalBatchId: 'jb-r1',
          orderId: 'ord-1',
          paymentLegId: 'leg-1',
          accountCode: AccountCode.merchantClearing,
          debitMinor: 0,
          creditMinor: 40000,
          entryType: LedgerEntryType.refund,
          entryHash: 'hash-2',
          createdAtServerMs: 1700000000500,
        ),
      ];

      await repo.applyRefundWithOcc(
        refund: const RefundRecord(
          id: 'ref-1',
          orderId: 'ord-1',
          paymentLegId: 'leg-1',
          idempotencyKey: 'idem-ref-1',
          amountMinor: 40000,
          reasonCode: StructuredReasonCode.customerCancellation,
          authorizedBySupervisorId: 'op-supervisor-01',
          gatewayRefundRef: 'gw-ref-1',
          createdAtServerMs: 1700000000500,
        ),
        expectedVersion: 1,
        ledgerEntries: refundEntries,
      );

      final updatedOrder = await repo.getOrderById('ord-1');
      expect(updatedOrder?.refundableRemainingMinor, 60000);
      expect(updatedOrder?.version, 2);

      await expectLater(
        () => repo.applyRefundWithOcc(
          refund: const RefundRecord(
            id: 'ref-2',
            orderId: 'ord-1',
            paymentLegId: 'leg-1',
            idempotencyKey: 'idem-ref-2',
            amountMinor: 20000,
            reasonCode: StructuredReasonCode.customerCancellation,
            authorizedBySupervisorId: 'op-supervisor-01',
            gatewayRefundRef: 'gw-ref-2',
            createdAtServerMs: 1700000000600,
          ),
          expectedVersion: 1,
          ledgerEntries: refundEntries,
        ),
        throwsA(isA<ConcurrentRefundException>()),
      );
    });
  });
}
