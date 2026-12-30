import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/entities/catalog_item.dart' as domain;
import 'package:pos/domain/entities/catalog_item_category.dart' as domain;
import 'package:pos/domain/entities/eod_reconciliation.dart' as domain;
import 'package:pos/domain/entities/exception_event.dart' as domain;
import 'package:pos/domain/entities/ledger_entry.dart' as domain;
import 'package:pos/domain/entities/offline_queue_item.dart' as domain;
import 'package:pos/domain/entities/operator.dart' as domain;
import 'package:pos/domain/entities/order.dart' as domain;
import 'package:pos/domain/entities/order_line_item.dart' as domain;
import 'package:pos/domain/entities/payment_leg.dart' as domain;
import 'package:pos/domain/entities/refund_record.dart' as domain;
import 'package:pos/domain/entities/shift_session.dart' as domain;
import 'package:pos/domain/entities/terminal_config.dart' as domain;
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/ports/wal_repository_port.dart';

class WalDao implements WalRepositoryPort {
  WalDao(this._db);

  final PosDatabase _db;

  @override
  Future<domain.TerminalConfig?> getTerminalConfig() async {
    final row = await (_db.select(_db.terminalConfigs)..limit(1)).getSingleOrNull();
    if (row == null) {
      return null;
    }
    return domain.TerminalConfig(
      terminalId: row.terminalId,
      storeName: row.storeName,
      branchCode: row.branchCode,
      registerLabel: row.registerLabel,
      defaultFloatMinor: row.defaultFloatMinor,
      inventoryTrackingEnabled: row.inventoryTrackingEnabled,
    );
  }

  Future<void> insertTerminalConfigIfAbsent(domain.TerminalConfig config) async {
    await _db
        .into(_db.terminalConfigs)
        .insert(
          TerminalConfigsCompanion.insert(
            terminalId: config.terminalId,
            storeName: config.storeName,
            branchCode: config.branchCode,
            registerLabel: config.registerLabel,
            defaultFloatMinor: config.defaultFloatMinor,
            inventoryTrackingEnabled: Value<bool>(config.inventoryTrackingEnabled),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<List<domain.Operator>> getActiveOperators() async {
    final rows =
        await (_db.select(_db.operators)
              ..where((t) => t.isActive.equals(true))
              ..orderBy(<OrderClauseGenerator<$OperatorsTable>>[
                (t) => OrderingTerm.asc(t.displayName),
              ]))
            .get();
    return rows
        .map(
          (row) => domain.Operator(
            id: row.id,
            displayName: row.displayName,
            shortName: row.shortName,
            role: row.role,
            pinHash: row.pinHash,
            isActive: row.isActive,
          ),
        )
        .toList();
  }

  Future<void> insertOperatorIfAbsent(domain.Operator operator) async {
    await _db
        .into(_db.operators)
        .insert(
          OperatorsCompanion.insert(
            id: operator.id,
            displayName: operator.displayName,
            shortName: operator.shortName,
            role: operator.role,
            pinHash: operator.pinHash,
            isActive: Value<bool>(operator.isActive),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<List<domain.CatalogItemCategory>> getActiveCatalogCategories() async {
    final rows =
        await (_db.select(_db.catalogCategories)
              ..orderBy(<OrderClauseGenerator<$CatalogCategoriesTable>>[
                (t) => OrderingTerm.asc(t.name),
              ]))
            .get();
    return rows.map((row) => domain.CatalogItemCategory(id: row.id, name: row.name)).toList();
  }

  Future<void> insertCatalogCategoryIfAbsent(domain.CatalogItemCategory category) async {
    await _db
        .into(_db.catalogCategories)
        .insert(
          CatalogCategoriesCompanion.insert(id: category.id, name: category.name),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<List<domain.CatalogItem>> getActiveCatalogItems() async {
    final rows =
        await (_db.select(_db.catalogItems)
              ..where((t) => t.isActive.equals(true))
              ..orderBy(<OrderClauseGenerator<$CatalogItemsTable>>[
                (t) => OrderingTerm.asc(t.categoryName),
                (t) => OrderingTerm.asc(t.sku),
              ]))
            .get();
    return rows
        .map(
          (row) => domain.CatalogItem(
            id: row.id,
            sku: row.sku,
            name: row.name,
            categoryId: row.categoryId,
            categoryName: row.categoryName,
            unitPriceMinor: row.unitPriceMinor,
            thumbnailUrl: row.thumbnailUrl,
            isActive: row.isActive,
          ),
        )
        .toList();
  }

  Future<void> insertCatalogItemIfAbsent(domain.CatalogItem item) async {
    await _db
        .into(_db.catalogItems)
        .insert(
          CatalogItemsCompanion.insert(
            id: item.id,
            sku: item.sku,
            name: item.name,
            categoryId: item.categoryId,
            categoryName: item.categoryName,
            unitPriceMinor: item.unitPriceMinor,
            thumbnailUrl: Value<String?>(item.thumbnailUrl),
            isActive: Value<bool>(item.isActive),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  @override
  Future<domain.ShiftSession?> getActiveShift() async {
    final row =
        await (_db.select(_db.shiftSessions)
              ..where(
                (t) =>
                    t.status.isInValues(<ShiftStatus>[ShiftStatus.open, ShiftStatus.locked]),
              )
              ..orderBy(<OrderClauseGenerator<$ShiftSessionsTable>>[
                (t) => OrderingTerm.desc(t.openedAtServerMs),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return _mapShift(row);
  }

  @override
  Future<void> saveShiftSession(domain.ShiftSession shift) async {
    await _db.transaction(() async {
      if (shift.status == ShiftStatus.open || shift.status == ShiftStatus.locked) {
        final conflicting =
            await (_db.select(_db.shiftSessions)
                  ..where(
                    (t) =>
                        t.terminalId.equals(shift.terminalId) &
                        t.status.isInValues(<ShiftStatus>[ShiftStatus.open, ShiftStatus.locked]) &
                        t.id.equals(shift.id).not(),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (conflicting != null) {
          throw SingleActiveShiftException(
            'Terminal ${shift.terminalId} already has an active shift (${conflicting.id}).',
          );
        }
      }

      await _db
          .into(_db.shiftSessions)
          .insert(
            ShiftSessionsCompanion.insert(
              id: shift.id,
              terminalId: shift.terminalId,
              batchNumber: shift.batchNumber,
              batchStatus: shift.batchStatus,
              ownerOperatorId: shift.ownerOperatorId,
              activeOperatorId: shift.activeOperatorId,
              openingFloatMinor: shift.openingFloatMinor,
              status: shift.status,
              openedAtServerMs: shift.openedAtServerMs,
              openedAtMonotonicMs: shift.openedAtMonotonicMs,
              closedAtServerMs: Value<int?>(shift.closedAtServerMs),
            ),
            onConflict: DoUpdate(
              (old) => ShiftSessionsCompanion(
                batchStatus: Value<BatchStatus>(shift.batchStatus),
                activeOperatorId: Value<String>(shift.activeOperatorId),
                status: Value<ShiftStatus>(shift.status),
                closedAtServerMs: Value<int?>(shift.closedAtServerMs),
              ),
            ),
          );
    });
  }

  @override
  Future<void> commitOrderAndLegs({
    required domain.Order order,
    required List<domain.OrderLineItem> lineItems,
    required List<domain.PaymentLeg> legs,
  }) async {
    await _db.transaction(() async {
      await _db
          .into(_db.orders)
          .insert(
            OrdersCompanion.insert(
              id: order.id,
              receiptNumber: order.receiptNumber,
              shiftId: order.shiftId,
              operatorId: order.operatorId,
              note: Value<String?>(order.note),
              subtotalMinor: order.subtotalMinor,
              discountMode: order.discountMode,
              discountMinor: order.discountMinor,
              netTaxableMinor: order.netTaxableMinor,
              taxMinor: order.taxMinor,
              cashRoundingMinor: order.cashRoundingMinor,
              mdrMinor: order.mdrMinor,
              totalMinor: order.totalMinor,
              refundableRemainingMinor: order.refundableRemainingMinor,
              status: order.status,
              version: Value<int>(order.version),
              createdAtServerMs: order.createdAtServerMs,
              updatedAtServerMs: order.updatedAtServerMs,
            ),
          );

      for (final item in lineItems) {
        await _db
            .into(_db.orderLineItems)
            .insert(
              OrderLineItemsCompanion.insert(
                id: item.id,
                orderId: item.orderId,
                catalogItemId: Value<String?>(item.catalogItemId),
                sku: item.sku,
                name: item.name,
                unitPriceMinor: item.unitPriceMinor,
                quantity: item.quantity,
                lineTotalMinor: item.lineTotalMinor,
                customNote: Value<String?>(item.customNote),
              ),
            );
      }

      for (final leg in legs) {
        await _insertPaymentLeg(leg);
      }
    });
  }

  @override
  Future<domain.Order?> getOrderById(String orderId) async {
    final row =
        await (_db.select(_db.orders)
              ..where((t) => t.id.equals(orderId))
              ..limit(1))
            .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return _mapOrder(row);
  }

  @override
  Future<List<domain.Order>> getHeldOrders(String shiftId) async {
    final rows =
        await (_db.select(_db.orders)
              ..where(
                (t) =>
                    t.shiftId.equals(shiftId) &
                    t.status.equalsValue(OrderStatus.draft) &
                    t.note.isNotNull(),
              )
              ..orderBy(<OrderClauseGenerator<$OrdersTable>>[
                (t) => OrderingTerm.asc(t.createdAtServerMs),
              ]))
            .get();
    return rows.map(_mapOrder).toList();
  }

  @override
  Future<List<domain.PaymentLeg>> getLegsForOrder(String orderId) async {
    final rows =
        await (_db.select(_db.paymentLegs)
              ..where((t) => t.orderId.equals(orderId))
              ..orderBy(<OrderClauseGenerator<$PaymentLegsTable>>[
                (t) => OrderingTerm.asc(t.legIndex),
              ]))
            .get();
    return rows.map(_mapPaymentLeg).toList();
  }

  @override
  Future<List<domain.PaymentLeg>> getUnresolvedLegs() async {
    final rows =
        await (_db.select(_db.paymentLegs)
              ..where(
                (t) => t.fsmState.isInValues(<PaymentLegState>[
                  PaymentLegState.initiated,
                  PaymentLegState.inFlight,
                  PaymentLegState.held,
                  PaymentLegState.unknownTimeout,
                  PaymentLegState.compensating,
                ]),
              )
              ..orderBy(<OrderClauseGenerator<$PaymentLegsTable>>[
                (t) => OrderingTerm.asc(t.createdAtServerMs),
              ]))
            .get();
    return rows.map(_mapPaymentLeg).toList();
  }

  @override
  Future<void> updatePaymentLeg(domain.PaymentLeg leg) async {
    await (_db.update(_db.paymentLegs)..where((t) => t.id.equals(leg.id))).write(
      PaymentLegsCompanion(
        cashTenderedMinor: Value<int?>(leg.cashTenderedMinor),
        cashChangeMinor: Value<int?>(leg.cashChangeMinor),
        fsmState: Value<PaymentLegState>(leg.fsmState),
        fsmRank: Value<int>(leg.fsmRank),
        serverEventSeq: Value<int>(leg.serverEventSeq),
        edcReference: Value<String?>(leg.edcReference),
        approvalCode: Value<String?>(leg.approvalCode),
        maskedPan: Value<String?>(leg.maskedPan),
        cardTokenHash: Value<String?>(leg.cardTokenHash),
        gatewayIntentId: Value<String?>(leg.gatewayIntentId),
        batchId: Value<String?>(leg.batchId),
        printCount: Value<int>(leg.printCount),
        expiresAtMonotonicMs: Value<int?>(leg.expiresAtMonotonicMs),
        updatedAtServerMs: Value<int>(leg.updatedAtServerMs),
      ),
    );
  }

  @override
  Future<void> appendLedgerBatch(List<domain.LedgerEntry> entries) async {
    _validateBalancedLedgerBatch(entries);
    await _db.transaction(() async {
      for (final entry in entries) {
        await _insertLedgerEntry(entry);
      }
    });
  }

  @override
  Future<List<domain.LedgerEntry>> getLedgerEntriesForOrder(String orderId) async {
    final rows =
        await (_db.select(_db.ledgerEntries)
              ..where((t) => t.orderId.equals(orderId))
              ..orderBy(<OrderClauseGenerator<$LedgerEntriesTable>>[
                (t) => OrderingTerm.asc(t.createdAtServerMs),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return rows.map(_mapLedgerEntry).toList();
  }

  @override
  Future<void> applyRefundWithOcc({
    required domain.RefundRecord refund,
    required int expectedVersion,
    required List<domain.LedgerEntry> ledgerEntries,
  }) async {
    if (refund.amountMinor <= 0) {
      throw ArgumentError.value(refund.amountMinor, 'refund.amountMinor', 'must be positive');
    }
    _validateBalancedLedgerBatch(ledgerEntries);

    await _db.transaction(() async {
      final target =
          await (_db.select(_db.orders)
                ..where(
                  (t) =>
                      t.id.equals(refund.orderId) &
                      t.refundableRemainingMinor.isBiggerOrEqualValue(refund.amountMinor) &
                      t.version.equals(expectedVersion),
                )
                ..limit(1))
              .getSingleOrNull();

      if (target == null) {
        throw ConcurrentRefundException(
          'Stale version $expectedVersion or insufficient balance for refund '
          '${refund.amountMinor} on order ${refund.orderId}.',
        );
      }

      final nextRemaining = target.refundableRemainingMinor - refund.amountMinor;
      final nextStatus = nextRemaining == 0 ? OrderStatus.voided : OrderStatus.partiallyRefunded;

      final updatedRows =
          await (_db.update(_db.orders)..where(
                (t) =>
                    t.id.equals(refund.orderId) &
                    t.refundableRemainingMinor.isBiggerOrEqualValue(refund.amountMinor) &
                    t.version.equals(expectedVersion),
              ))
              .write(
                OrdersCompanion(
                  refundableRemainingMinor: Value<int>(nextRemaining),
                  version: Value<int>(expectedVersion + 1),
                  status: Value<OrderStatus>(nextStatus),
                  updatedAtServerMs: Value<int>(refund.createdAtServerMs),
                ),
              );

      if (updatedRows == 0) {
        throw ConcurrentRefundException(
          'Stale version $expectedVersion or insufficient balance for refund '
          '${refund.amountMinor} on order ${refund.orderId}.',
        );
      }

      await _db
          .into(_db.refundRecords)
          .insert(
            RefundRecordsCompanion.insert(
              id: refund.id,
              orderId: refund.orderId,
              paymentLegId: refund.paymentLegId,
              idempotencyKey: refund.idempotencyKey,
              amountMinor: refund.amountMinor,
              reasonCode: refund.reasonCode,
              authorizedBySupervisorId: refund.authorizedBySupervisorId,
              gatewayRefundRef: refund.gatewayRefundRef,
              createdAtServerMs: refund.createdAtServerMs,
            ),
          );

      for (final entry in ledgerEntries) {
        await _insertLedgerEntry(entry);
      }
    });
  }

  @override
  Future<void> enqueueOfflineItem(domain.OfflineQueueItem item) async {
    await _db
        .into(_db.offlineQueueItems)
        .insert(
          OfflineQueueItemsCompanion.insert(
            id: item.id,
            paymentLegId: item.paymentLegId,
            payloadJson: item.payloadJson,
            maskedCardHash: Value<String?>(item.maskedCardHash),
            queuedAtMonotonicMs: item.queuedAtMonotonicMs,
            ttlMs: item.ttlMs,
            retryCount: Value<int>(item.retryCount),
            replayStatus: item.replayStatus,
            lastError: Value<String?>(item.lastError),
          ),
        );
  }

  @override
  Future<List<domain.OfflineQueueItem>> getOfflineQueue() async {
    final rows =
        await (_db.select(_db.offlineQueueItems)
              ..orderBy(<OrderClauseGenerator<$OfflineQueueItemsTable>>[
                (t) => OrderingTerm.asc(t.queuedAtMonotonicMs),
                (t) => OrderingTerm.asc(t.id),
              ]))
            .get();
    return rows.map(_mapOfflineQueueItem).toList();
  }

  @override
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) async {
    final countExp = _db.offlineQueueItems.id.count();
    final exposureExp = _db.paymentLegs.amountMinor.sum();
    final aggQuery =
        _db.selectOnly(_db.offlineQueueItems).join(<Join<HasResultSet, dynamic>>[
          innerJoin(
            _db.paymentLegs,
            _db.paymentLegs.id.equalsExp(_db.offlineQueueItems.paymentLegId),
          ),
        ])
          ..addColumns(<Expression<Object>>[countExp, exposureExp])
          ..where(
            _db.offlineQueueItems.replayStatus.equalsValue(OfflineReplayStatus.queued) &
                (_db.offlineQueueItems.queuedAtMonotonicMs + _db.offlineQueueItems.ttlMs)
                    .isBiggerOrEqualValue(nowMonotonicMs),
          );
    final aggRow = await aggQuery.getSingle();

    var cardAttemptsLastHour = 0;
    if (maskedCardHash != null && maskedCardHash.isNotEmpty) {
      final windowStartMs = nowMonotonicMs - PosInvariants.offlineCardVelocityWindowMs;
      final attemptsExp = _db.offlineQueueItems.id.count();
      cardAttemptsLastHour =
          await (_db.selectOnly(_db.offlineQueueItems)
                ..addColumns(<Expression<Object>>[attemptsExp])
                ..where(
                  _db.offlineQueueItems.maskedCardHash.equals(maskedCardHash) &
                      _db.offlineQueueItems.replayStatus.isInValues(<OfflineReplayStatus>[
                        OfflineReplayStatus.queued,
                        OfflineReplayStatus.syncing,
                        OfflineReplayStatus.settled,
                      ]) &
                      _db.offlineQueueItems.queuedAtMonotonicMs.isBiggerOrEqualValue(
                        windowStartMs,
                      ) &
                      _db.offlineQueueItems.queuedAtMonotonicMs.isSmallerOrEqualValue(
                        nowMonotonicMs,
                      ),
                ))
              .map((row) => row.read(attemptsExp) ?? 0)
              .getSingle();
    }

    return OfflineCapSnapshot(
      queuedCount: aggRow.read(countExp) ?? 0,
      cumulativeExposureMinor: aggRow.read(exposureExp) ?? 0,
      cardAttemptsLastHour: cardAttemptsLastHour,
    );
  }

  Future<void> assertOfflineEligible({
    required int amountMinor,
    required String? maskedCardHash,
    required int ttlMs,
    required int nowMonotonicMs,
  }) async {
    if (amountMinor > PosInvariants.offlineMaxSingleTicketMinor) {
      throw OfflineCapExceededException(
        'Single ticket $amountMinor exceeds Rp 500.000 offline cap.',
      );
    }
    if (ttlMs != PosInvariants.offlineQueueTtlMs) {
      throw OfflineCapExceededException(
        'Offline TTL $ttlMs ms must equal ${PosInvariants.offlineQueueTtlMs} ms (4h monotonic).',
      );
    }
    final snapshot = await getOfflineCapSnapshot(
      maskedCardHash: maskedCardHash,
      nowMonotonicMs: nowMonotonicMs,
    );
    if (snapshot.queuedCount >= PosInvariants.offlineMaxQueuedCount) {
      throw OfflineCapExceededException(
        'Offline queue count ${snapshot.queuedCount} reached max ${PosInvariants.offlineMaxQueuedCount}.',
      );
    }
    if (snapshot.cumulativeExposureMinor + amountMinor >
        PosInvariants.offlineMaxCumulativeExposureMinor) {
      throw OfflineCapExceededException(
        'Cumulative exposure ${snapshot.cumulativeExposureMinor + amountMinor} exceeds '
        '${PosInvariants.offlineMaxCumulativeExposureMinor}.',
      );
    }
    if (maskedCardHash != null &&
        snapshot.cardAttemptsLastHour >= PosInvariants.offlineMaxCardAttemptsPerHour) {
      throw OfflineCapExceededException(
        'Card velocity ${snapshot.cardAttemptsLastHour}/hr reached max '
        '${PosInvariants.offlineMaxCardAttemptsPerHour}/hr.',
      );
    }
  }

  @override
  Future<void> saveExceptionEvent(domain.ExceptionEvent event) async {
    await _db
        .into(_db.exceptionEvents)
        .insert(
          ExceptionEventsCompanion.insert(
            id: event.id,
            type: event.type,
            orderId: Value<String?>(event.orderId),
            paymentLegId: Value<String?>(event.paymentLegId),
            gatewayRef: event.gatewayRef,
            amountMinor: event.amountMinor,
            latencyDeltaMs: Value<int?>(event.latencyDeltaMs),
            status: event.status,
            reasonCode: Value<StructuredReasonCode?>(event.reasonCode),
            resolvedBySupervisorId: Value<String?>(event.resolvedBySupervisorId),
            createdAtServerMs: event.createdAtServerMs,
            resolvedAtServerMs: Value<int?>(event.resolvedAtServerMs),
          ),
          onConflict: DoUpdate(
            (old) => ExceptionEventsCompanion(
              status: Value<ExceptionStatus>(event.status),
              reasonCode: Value<StructuredReasonCode?>(event.reasonCode),
              resolvedBySupervisorId: Value<String?>(event.resolvedBySupervisorId),
              resolvedAtServerMs: Value<int?>(event.resolvedAtServerMs),
            ),
          ),
        );
  }

  @override
  Future<List<domain.ExceptionEvent>> getOpenExceptions() async {
    final rows =
        await (_db.select(_db.exceptionEvents)
              ..where((t) => t.status.equalsValue(ExceptionStatus.open))
              ..orderBy(<OrderClauseGenerator<$ExceptionEventsTable>>[
                (t) => OrderingTerm.asc(t.createdAtServerMs),
              ]))
            .get();
    return rows.map(_mapExceptionEvent).toList();
  }

  @override
  Future<void> saveEodReconciliation(domain.EodReconciliation reconciliation) async {
    await _db
        .into(_db.eodReconciliations)
        .insert(
          EodReconciliationsCompanion.insert(
            id: reconciliation.id,
            shiftId: reconciliation.shiftId,
            batchNumber: reconciliation.batchNumber,
            cardWalTotalMinor: reconciliation.cardWalTotalMinor,
            cardEdcTotalMinor: reconciliation.cardEdcTotalMinor,
            cardAcquirerTotalMinor: reconciliation.cardAcquirerTotalMinor,
            cardVarianceMinor: reconciliation.cardVarianceMinor,
            qrisWalletWalTotalMinor: reconciliation.qrisWalletWalTotalMinor,
            qrisWalletAcquirerTotalMinor: reconciliation.qrisWalletAcquirerTotalMinor,
            qrisWalletVarianceMinor: reconciliation.qrisWalletVarianceMinor,
            expectedCashMinor: reconciliation.expectedCashMinor,
            countedCashMinor: reconciliation.countedCashMinor,
            cashVarianceMinor: reconciliation.cashVarianceMinor,
            overrideReasonCode: Value<StructuredReasonCode?>(reconciliation.overrideReasonCode),
            approvedBySupervisorId: Value<String?>(reconciliation.approvedBySupervisorId),
            auditPackHash: reconciliation.auditPackHash,
            closedAtServerMs: reconciliation.closedAtServerMs,
          ),
        );
  }

  @override
  Future<domain.EodReconciliation?> getLatestEodReconciliation() async {
    final row =
        await (_db.select(_db.eodReconciliations)
              ..orderBy(<OrderClauseGenerator<$EodReconciliationsTable>>[
                (t) => OrderingTerm.desc(t.closedAtServerMs),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return domain.EodReconciliation(
      id: row.id,
      shiftId: row.shiftId,
      batchNumber: row.batchNumber,
      cardWalTotalMinor: row.cardWalTotalMinor,
      cardEdcTotalMinor: row.cardEdcTotalMinor,
      cardAcquirerTotalMinor: row.cardAcquirerTotalMinor,
      cardVarianceMinor: row.cardVarianceMinor,
      qrisWalletWalTotalMinor: row.qrisWalletWalTotalMinor,
      qrisWalletAcquirerTotalMinor: row.qrisWalletAcquirerTotalMinor,
      qrisWalletVarianceMinor: row.qrisWalletVarianceMinor,
      expectedCashMinor: row.expectedCashMinor,
      countedCashMinor: row.countedCashMinor,
      cashVarianceMinor: row.cashVarianceMinor,
      overrideReasonCode: row.overrideReasonCode,
      approvedBySupervisorId: row.approvedBySupervisorId,
      auditPackHash: row.auditPackHash,
      closedAtServerMs: row.closedAtServerMs,
    );
  }

  @override
  Future<void> checkpointWalTruncate() => _db.checkpointWalTruncate();

  Future<void> _insertPaymentLeg(domain.PaymentLeg leg) async {
    await _db
        .into(_db.paymentLegs)
        .insert(
          PaymentLegsCompanion.insert(
            id: leg.id,
            orderId: leg.orderId,
            legIndex: leg.legIndex,
            idempotencyKey: leg.idempotencyKey,
            tenderType: leg.tenderType,
            amountMinor: leg.amountMinor,
            cashTenderedMinor: Value<int?>(leg.cashTenderedMinor),
            cashChangeMinor: Value<int?>(leg.cashChangeMinor),
            fsmState: leg.fsmState,
            fsmRank: leg.fsmRank,
            serverEventSeq: Value<int>(leg.serverEventSeq),
            edcReference: Value<String?>(leg.edcReference),
            approvalCode: Value<String?>(leg.approvalCode),
            maskedPan: Value<String?>(leg.maskedPan),
            cardTokenHash: Value<String?>(leg.cardTokenHash),
            gatewayIntentId: Value<String?>(leg.gatewayIntentId),
            batchId: Value<String?>(leg.batchId),
            printCount: Value<int>(leg.printCount),
            expiresAtMonotonicMs: Value<int?>(leg.expiresAtMonotonicMs),
            createdAtServerMs: leg.createdAtServerMs,
            updatedAtServerMs: leg.updatedAtServerMs,
          ),
        );
  }

  Future<void> _insertLedgerEntry(domain.LedgerEntry entry) async {
    await _db
        .into(_db.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            id: entry.id,
            journalBatchId: entry.journalBatchId,
            orderId: entry.orderId,
            paymentLegId: entry.paymentLegId,
            accountCode: entry.accountCode,
            debitMinor: entry.debitMinor,
            creditMinor: entry.creditMinor,
            entryType: entry.entryType,
            entryHash: entry.entryHash,
            createdAtServerMs: entry.createdAtServerMs,
          ),
        );
  }

  void _validateBalancedLedgerBatch(List<domain.LedgerEntry> entries) {
    if (entries.isEmpty) {
      throw const UnbalancedLedgerBatchException('Ledger batch must not be empty.');
    }
    var totalDebit = 0;
    var totalCredit = 0;
    for (final entry in entries) {
      totalDebit += entry.debitMinor;
      totalCredit += entry.creditMinor;
    }
    if (totalDebit != totalCredit) {
      throw UnbalancedLedgerBatchException('Ledger batch DR ($totalDebit) != CR ($totalCredit).');
    }
  }

  domain.ShiftSession _mapShift(ShiftSessionRow row) {
    return domain.ShiftSession(
      id: row.id,
      terminalId: row.terminalId,
      batchNumber: row.batchNumber,
      batchStatus: row.batchStatus,
      ownerOperatorId: row.ownerOperatorId,
      activeOperatorId: row.activeOperatorId,
      openingFloatMinor: row.openingFloatMinor,
      status: row.status,
      openedAtServerMs: row.openedAtServerMs,
      openedAtMonotonicMs: row.openedAtMonotonicMs,
      closedAtServerMs: row.closedAtServerMs,
    );
  }

  domain.Order _mapOrder(OrderRow row) {
    return domain.Order(
      id: row.id,
      receiptNumber: row.receiptNumber,
      shiftId: row.shiftId,
      operatorId: row.operatorId,
      note: row.note,
      subtotalMinor: row.subtotalMinor,
      discountMode: row.discountMode,
      discountMinor: row.discountMinor,
      netTaxableMinor: row.netTaxableMinor,
      taxMinor: row.taxMinor,
      cashRoundingMinor: row.cashRoundingMinor,
      mdrMinor: row.mdrMinor,
      totalMinor: row.totalMinor,
      refundableRemainingMinor: row.refundableRemainingMinor,
      status: row.status,
      version: row.version,
      createdAtServerMs: row.createdAtServerMs,
      updatedAtServerMs: row.updatedAtServerMs,
    );
  }

  domain.PaymentLeg _mapPaymentLeg(PaymentLegRow row) {
    return domain.PaymentLeg(
      id: row.id,
      orderId: row.orderId,
      legIndex: row.legIndex,
      idempotencyKey: row.idempotencyKey,
      tenderType: row.tenderType,
      amountMinor: row.amountMinor,
      cashTenderedMinor: row.cashTenderedMinor,
      cashChangeMinor: row.cashChangeMinor,
      fsmState: row.fsmState,
      fsmRank: row.fsmRank,
      serverEventSeq: row.serverEventSeq,
      edcReference: row.edcReference,
      approvalCode: row.approvalCode,
      maskedPan: row.maskedPan,
      cardTokenHash: row.cardTokenHash,
      gatewayIntentId: row.gatewayIntentId,
      batchId: row.batchId,
      printCount: row.printCount,
      expiresAtMonotonicMs: row.expiresAtMonotonicMs,
      createdAtServerMs: row.createdAtServerMs,
      updatedAtServerMs: row.updatedAtServerMs,
    );
  }

  domain.LedgerEntry _mapLedgerEntry(LedgerEntryRow row) {
    return domain.LedgerEntry(
      id: row.id,
      journalBatchId: row.journalBatchId,
      orderId: row.orderId,
      paymentLegId: row.paymentLegId,
      accountCode: row.accountCode,
      debitMinor: row.debitMinor,
      creditMinor: row.creditMinor,
      entryType: row.entryType,
      entryHash: row.entryHash,
      createdAtServerMs: row.createdAtServerMs,
    );
  }

  domain.OfflineQueueItem _mapOfflineQueueItem(OfflineQueueItemRow row) {
    return domain.OfflineQueueItem(
      id: row.id,
      paymentLegId: row.paymentLegId,
      payloadJson: row.payloadJson,
      maskedCardHash: row.maskedCardHash,
      queuedAtMonotonicMs: row.queuedAtMonotonicMs,
      ttlMs: row.ttlMs,
      retryCount: row.retryCount,
      replayStatus: row.replayStatus,
      lastError: row.lastError,
    );
  }

  domain.ExceptionEvent _mapExceptionEvent(ExceptionEventRow row) {
    return domain.ExceptionEvent(
      id: row.id,
      type: row.type,
      orderId: row.orderId,
      paymentLegId: row.paymentLegId,
      gatewayRef: row.gatewayRef,
      amountMinor: row.amountMinor,
      latencyDeltaMs: row.latencyDeltaMs,
      status: row.status,
      reasonCode: row.reasonCode,
      resolvedBySupervisorId: row.resolvedBySupervisorId,
      createdAtServerMs: row.createdAtServerMs,
      resolvedAtServerMs: row.resolvedAtServerMs,
    );
  }
}
