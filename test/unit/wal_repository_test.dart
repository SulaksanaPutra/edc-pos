import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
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
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  const testTerminal = TerminalConfig(
    moneySettings: idrStoreMoney,
    terminalId: 'POS-TEST-01',
    storeName: 'Test Store',
    branchCode: 'TEST-01',
    registerLabel: 'Register 01',
    defaultFloatMinor: Money(1500000, idr),
    inventoryTrackingEnabled: true,
  );
  const testCashier = Operator(
    id: 'op-cashier-01',
    displayName: 'Test Cashier',
    shortName: 'Cashier',
    role: OperatorRole.staff,
    pinHash: 'sha256:cashier_test',
  );
  const testSupervisor = Operator(
    id: 'op-supervisor-01',
    displayName: 'Test Supervisor',
    shortName: 'Supervisor',
    role: OperatorRole.supervisor,
    pinHash: 'sha256:supervisor_test',
  );
  const testCatalogItem = CatalogItem(
    id: 'cat-bev-01',
    sku: 'BEV-ESP',
    name: 'Double Espresso',
    categoryId: 'cat-bev',
    categoryName: 'Beverages',
    unitPriceMinor: Money(50000, idr),
  );

  Future<void> insertBaseMasterData(WalDao repo) async {
    await repo.insertTerminalConfigIfAbsent(testTerminal);
    await repo.insertOperatorIfAbsent(testCashier);
    await repo.insertOperatorIfAbsent(testSupervisor);
    await repo.insertCatalogItemIfAbsent(testCatalogItem);
  }

  group('WalDao', () {
    test('inserts master data idempotently and enforces single active shift', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalDao(db);

      await insertBaseMasterData(repo);
      await insertBaseMasterData(repo);

      final config = await repo.getTerminalConfig();
      expect(config?.storeName, 'Test Store');
      expect((await repo.getActiveOperators()).length, 2);
      expect((await repo.getActiveCatalogItems()).length, 1);

      await repo.saveShiftSession(
        const ShiftSession(
          id: 'shift-a',
          terminalId: 'POS-TEST-01',
          batchNumber: 1,
          batchStatus: BatchStatus.open,
          ownerOperatorId: 'op-cashier-01',
          activeOperatorId: 'op-cashier-01',
          openingFloatMinor: Money(1500000, idr),
          status: ShiftStatus.open,
          openedAtServerMs: 1700000000000,
          openedAtMonotonicMs: 1000,
        ),
      );

      await expectLater(
        () => repo.saveShiftSession(
          const ShiftSession(
            id: 'shift-b',
            terminalId: 'POS-TEST-01',
            batchNumber: 2,
            batchStatus: BatchStatus.open,
            ownerOperatorId: 'op-cashier-01',
            activeOperatorId: 'op-cashier-01',
            openingFloatMinor: Money(1500000, idr),
            status: ShiftStatus.open,
            openedAtServerMs: 1700000001000,
            openedAtMonotonicMs: 2000,
          ),
        ),
        throwsA(isA<SingleActiveShiftException>()),
      );
    });

    test('commits order + legs atomically and enforces OCC refund version guard', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalDao(db);

      await insertBaseMasterData(repo);
      await repo.saveShiftSession(
        const ShiftSession(
          id: 'shift-1',
          terminalId: 'POS-TEST-01',
          batchNumber: 1,
          batchStatus: BatchStatus.open,
          ownerOperatorId: 'op-cashier-01',
          activeOperatorId: 'op-cashier-01',
          openingFloatMinor: Money(1500000, idr),
          status: ShiftStatus.open,
          openedAtServerMs: 1700000000000,
          openedAtMonotonicMs: 1000,
        ),
      );

      await repo.commitOrderAndLegs(
        order: const Order(
          tax: idrTax,
          id: 'ord-1',
          receiptNumber: 'RCP-001',
          shiftId: 'shift-1',
          operatorId: 'op-cashier-01',
          subtotalMinor: Money(100000, idr),
          discountMode: DiscountMode.none,
          discountMinor: zeroIdr,
          netTaxableMinor: Money(100000, idr),
          taxMinor: zeroIdr,
          cashRoundingMinor: zeroIdr,
          mdrMinor: zeroIdr,
          totalMinor: Money(100000, idr),
          refundableRemainingMinor: Money(100000, idr),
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
            unitPriceMinor: Money(50000, idr),
            quantity: 2,
            lineTotalMinor: Money(100000, idr),
          ),
        ],
        legs: const <PaymentLeg>[
          PaymentLeg(
            id: 'leg-1',
            orderId: 'ord-1',
            legIndex: 0,
            idempotencyKey: 'idem-1',
            tenderType: TenderType.edcCard,
            amountMinor: Money(100000, idr),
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
          debitMinor: Money(40000, idr),
          creditMinor: zeroIdr,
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
          debitMinor: zeroIdr,
          creditMinor: Money(40000, idr),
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
          amountMinor: Money(40000, idr),
          reasonCode: StructuredReasonCode.customerCancellation,
          authorizedBySupervisorId: 'op-supervisor-01',
          gatewayRefundRef: 'gw-ref-1',
          createdAtServerMs: 1700000000500,
        ),
        expectedVersion: 1,
        ledgerEntries: refundEntries,
      );

      final updatedOrder = await repo.getOrderById('ord-1');
      expect(updatedOrder?.refundableRemainingMinor, const Money(60000, idr));
      expect(updatedOrder?.version, 2);

      await expectLater(
        () => repo.applyRefundWithOcc(
          refund: const RefundRecord(
            id: 'ref-2',
            orderId: 'ord-1',
            paymentLegId: 'leg-1',
            idempotencyKey: 'idem-ref-2',
            amountMinor: Money(20000, idr),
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
