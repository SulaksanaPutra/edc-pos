import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_exceptions.dart';
import 'package:aegistill_mpos/core/constants/pos_invariants.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/offline_queue_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/offline_replay_status.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<(AegisDatabase, WalRepositoryImpl)> openTestRepo() async {
    final database = AegisDatabase(NativeDatabase.memory());
    final repository = WalRepositoryImpl(database);
    await repository.dao.insertTerminalConfigIfAbsent(
      const TerminalConfig(
        terminalId: 'POS-TEST-01',
        storeName: 'Test Store',
        branchCode: 'TEST-01',
        registerLabel: 'Register 01',
        defaultFloatMinor: 1500000,
        inventoryTrackingEnabled: true,
      ),
    );
    await repository.dao.insertOperatorIfAbsent(
      const Operator(
        id: 'op-cashier-01',
        displayName: 'Test Cashier',
        shortName: 'Cashier',
        role: OperatorRole.cashier,
        pinHash: 'sha256:test',
      ),
    );
    await repository.dao.insertCatalogItemIfAbsent(
      const CatalogItem(
        id: 'cat-bev-01',
        sku: 'BEV-ESP',
        name: 'Double Espresso',
        category: CatalogCategory.bev,
        unitPriceMinor: 32000,
        stockCount: 100,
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
        openingFloatMinor: 1500000,
        status: ShiftStatus.open,
        openedAtServerMs: 1700000000000,
        openedAtMonotonicMs: 1000,
      ),
    );
    return (database, repository);
  }

  Future<void> seedOfflineOrder(
    WalRepositoryImpl repository, {
    required int index,
    required int amountMinor,
    required String cardHash,
    required int queuedAtMs,
  }) async {
    final orderId = 'ord-off-$index';
    final legId = 'leg-off-$index';
    await repository.commitOrderAndLegs(
      order: Order(
        id: orderId,
        receiptNumber: 'RCP-$index',
        shiftId: 'shift-1',
        operatorId: 'op-cashier-01',
        subtotalMinor: amountMinor,
        discountMode: DiscountMode.none,
        discountMinor: 0,
        netTaxableMinor: amountMinor,
        taxMinor: 0,
        cashRoundingMinor: 0,
        mdrMinor: 0,
        totalMinor: amountMinor,
        refundableRemainingMinor: amountMinor,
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
          unitPriceMinor: amountMinor,
          quantity: 1,
          lineTotalMinor: amountMinor,
        ),
      ],
      legs: <PaymentLeg>[
        PaymentLeg(
          id: legId,
          orderId: orderId,
          legIndex: 0,
          idempotencyKey: 'idem-off-$index',
          tenderType: TenderType.edcCard,
          amountMinor: amountMinor,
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
          () => repository.dao.assertOfflineEligible(
            amountMinor: 500001,
            maskedCardHash: 'card-a',
            ttlMs: PosInvariants.offlineQueueTtlMs,
            nowMonotonicMs: 10000,
          ),
          throwsA(isA<OfflineCapExceededException>()),
        );

        await expectLater(
          () => repository.dao.assertOfflineEligible(
            amountMinor: 100000,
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
          () => repository.dao.assertOfflineEligible(
            amountMinor: 100000,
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
          () => repository.dao.assertOfflineEligible(
            amountMinor: 300000,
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
        expect(snap.cumulativeExposureMinor, 1800000);
        expect(snap.cardAttemptsLastHour, 2);
      },
    );
  });
}
