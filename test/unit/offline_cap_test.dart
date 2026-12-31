import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  Future<(PosDatabase, WalDao)> openTestRepo() async {
    final database = PosDatabase(NativeDatabase.memory());
    final repository = WalDao(database);
    await repository.insertTerminalConfigIfAbsent(
      const TerminalConfig(
        moneySettings: idrStoreMoney,
        terminalId: 'POS-TEST-01',
        storeName: 'Test Store',
        branchCode: 'TEST-01',
        registerLabel: 'Register 01',
        defaultFloatMinor: Money(1500000, idr),
        inventoryTrackingEnabled: true,
      ),
    );
    await repository.insertOperatorIfAbsent(
      const Operator(
        id: 'op-cashier-01',
        displayName: 'Test Cashier',
        shortName: 'Cashier',
        role: OperatorRole.staff,
        pinHash: 'sha256:test',
      ),
    );
    await repository.insertCatalogItemIfAbsent(
      const CatalogItem(
        id: 'cat-bev-01',
        sku: 'BEV-ESP',
        name: 'Double Espresso',
        categoryId: 'cat-bev',
        categoryName: 'Beverages',
        unitPriceMinor: Money(32000, idr),
      ),
    );
    await repository.saveShiftSession(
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
    return (database, repository);
  }

  Future<void> seedOfflineOrder(
    WalDao repository, {
    required int index,
    required int amountMinor,
    required String cardHash,
    required int queuedAtMs,
  }) async {
    final orderId = 'ord-off-$index';
    final legId = 'leg-off-$index';
    await repository.commitOrderAndLegs(
      order: Order(
        tax: idrTax,
        id: orderId,
        receiptNumber: 'RCP-$index',
        shiftId: 'shift-1',
        operatorId: 'op-cashier-01',
        subtotalMinor: Money(amountMinor, idr),
        discountMode: DiscountMode.none,
        discountMinor: zeroIdr,
        netTaxableMinor: Money(amountMinor, idr),
        taxMinor: zeroIdr,
        cashRoundingMinor: zeroIdr,
        mdrMinor: zeroIdr,
        totalMinor: Money(amountMinor, idr),
        refundableRemainingMinor: Money(amountMinor, idr),
        status: OrderStatus.paid,
        version: 1,
        createdAtServerMs: 1700000000000 + index,
        updatedAtServerMs: 1700000000000 + index,
      ),
      lineItems: <OrderLineItem>[
        OrderLineItem(
          id: 'li-$index',
          orderId: orderId,
          catalogItemId: 'cat-bev-01',
          sku: 'BEV-ESP',
          name: 'Double Espresso',
          unitPriceMinor: Money(amountMinor, idr),
          quantity: 1,
          lineTotalMinor: Money(amountMinor, idr),
        ),
      ],
      legs: <PaymentLeg>[
        PaymentLeg(
          id: legId,
          orderId: orderId,
          legIndex: 0,
          idempotencyKey: 'idem-off-$index',
          tenderType: TenderType.edcCard,
          amountMinor: Money(amountMinor, idr),
          fsmState: PaymentLegState.initiated,
          fsmRank: 0,
          serverEventSeq: 0,
          createdAtServerMs: 1700000000000 + index,
          updatedAtServerMs: 1700000000000 + index,
        ),
      ],
    );

    await repository.enqueueOfflineItem(
      OfflineQueueItem(
        id: 'oq-$index',
        paymentLegId: legId,
        payloadJson: '{"leg":"$legId"}',
        maskedCardHash: cardHash,
        queuedAtMonotonicMs: queuedAtMs,
        ttlMs: PosInvariants.offlineQueueTtlMs,
        retryCount: 0,
        replayStatus: OfflineReplayStatus.queued,
      ),
    );
  }

  group('Offline 5-Cap Risk Limits (DB-05)', () {
    test(
      'enforces single-ticket, TTL, card velocity, cumulative exposure, and count caps',
      () async {
        final (database, repository) = await openTestRepo();
        addTearDown(database.close);

        await expectLater(
          () => repository.assertOfflineEligible(
            amountMinor: const Money(500001, idr),
            maskedCardHash: 'card-a',
            ttlMs: PosInvariants.offlineQueueTtlMs,
            nowMonotonicMs: 10000,
          ),
          throwsA(isA<OfflineCapExceededException>()),
        );

        await expectLater(
          () => repository.assertOfflineEligible(
            amountMinor: const Money(100000, idr),
            maskedCardHash: 'card-a',
            ttlMs: 1000,
            nowMonotonicMs: 10000,
          ),
          throwsA(isA<OfflineCapExceededException>()),
        );

        await seedOfflineOrder(
          repository,
          index: 1,
          amountMinor: 400000,
          cardHash: 'card-vel',
          queuedAtMs: 5000,
        );
        await seedOfflineOrder(
          repository,
          index: 2,
          amountMinor: 400000,
          cardHash: 'card-vel',
          queuedAtMs: 6000,
        );
        await expectLater(
          () => repository.assertOfflineEligible(
            amountMinor: const Money(100000, idr),
            maskedCardHash: 'card-vel',
            ttlMs: PosInvariants.offlineQueueTtlMs,
            nowMonotonicMs: 10000,
          ),
          throwsA(isA<OfflineCapExceededException>()),
        );

        await seedOfflineOrder(
          repository,
          index: 3,
          amountMinor: 500000,
          cardHash: 'card-b',
          queuedAtMs: 7000,
        );
        await seedOfflineOrder(
          repository,
          index: 4,
          amountMinor: 500000,
          cardHash: 'card-c',
          queuedAtMs: 8000,
        );
        await expectLater(
          () => repository.assertOfflineEligible(
            amountMinor: const Money(300000, idr),
            maskedCardHash: 'card-d',
            ttlMs: PosInvariants.offlineQueueTtlMs,
            nowMonotonicMs: 10000,
          ),
          throwsA(isA<OfflineCapExceededException>()),
        );

        final snap = await repository.getOfflineCapSnapshot(
          maskedCardHash: 'card-vel',
          nowMonotonicMs: 10000,
        );
        expect(snap.queuedCount, 4);
        expect(snap.cumulativeExposureMinor, const Money(1800000, idr));
        expect(snap.cardAttemptsLastHour, 2);
      },
    );
  });
}
