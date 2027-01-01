import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/currency_dao.dart';
import 'package:pos/adapters/database/daos/terminal_config_mapper.dart';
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
import 'package:pos/domain/entities/order_void.dart';
import 'package:pos/domain/entities/payment_leg.dart' as domain;
import 'package:pos/domain/entities/refund_record.dart' as domain;
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/entities/shift_session.dart' as domain;
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/entities/terminal_config.dart' as domain;
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/fsm/payment_leg_fsm.dart';
import 'package:pos/domain/ledger/order_reversal_journal.dart';
import 'package:pos/domain/ledger/reversal_rejected_exception.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/store_settings_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

class WalDao implements WalRepositoryPort, StoreSettingsPort {
  WalDao(this._db);

  final PosDatabase _db;
  late final CurrencyDao _currencies = CurrencyDao(_db);

  @override
  Future<domain.TerminalConfig?> getTerminalConfig() async {
    final row = await (_db.select(_db.terminalConfigs)..limit(1)).getSingleOrNull();
    if (row == null) {
      return null;
    }
    return terminalConfigFromRow(row);
  }

  Future<void> insertTerminalConfigIfAbsent(domain.TerminalConfig config) async {
    await _currencies.upsert(config.moneySettings.currency);
    await _db
        .into(_db.terminalConfigs)
        .insert(terminalConfigToCompanion(config), mode: InsertMode.insertOrIgnore);
  }

  @override
  Future<StoreMoneySettings> requireMoneySettings() async {
    final config = await getTerminalConfig();
    if (config == null) {
      throw const StoreNotConfiguredException();
    }
    return config.moneySettings;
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
        await (_db.select(_db.catalogCategories)..orderBy(
              <OrderClauseGenerator<$CatalogCategoriesTable>>[(t) => OrderingTerm.asc(t.name)],
            ))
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
    return _currencies.mapRows(
      rows,
      (row) => row.currencyCode,
      (row, currency) => domain.CatalogItem(
        id: row.id,
        sku: row.sku,
        name: row.name,
        categoryId: row.categoryId,
        categoryName: row.categoryName,
        unitPriceMinor: Money(row.unitPriceMinor, currency),
        thumbnailUrl: row.thumbnailUrl,
        isActive: row.isActive,
      ),
    );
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
            currencyCode: item.unitPriceMinor.currency.code,
            unitPriceMinor: item.unitPriceMinor.minor,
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
                (t) => t.status.isInValues(<ShiftStatus>[ShiftStatus.open, ShiftStatus.locked]),
              )
              ..orderBy(<OrderClauseGenerator<$ShiftSessionsTable>>[
                (t) => OrderingTerm.desc(t.openedAtServerMs),
              ])
              ..limit(1))
            .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return shiftFromRow(row, await _currencies.byCode(row.currencyCode));
  }

  @override
  Future<int> getNextBatchNumber() async {
    final lastSettled = _db.shiftSessions.batchNumber.max();
    final row =
        await (_db.selectOnly(_db.shiftSessions)
              ..addColumns(<Expression<Object>>[lastSettled])
              ..where(_db.shiftSessions.batchStatus.equalsValue(BatchStatus.settled)))
            .getSingle();
    return (row.read(lastSettled) ?? 0) + 1;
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
              currencyCode: shift.openingFloatMinor.currency.code,
              openingFloatMinor: shift.openingFloatMinor.minor,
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
              shiftId: Value<String?>(order.shiftId),
              resellerId: Value<String?>(order.resellerId),
              resellerBookingJson: Value<String?>(_encodeBooking(order.resellerBooking)),
              operatorId: order.operatorId,
              note: Value<String?>(order.note),
              currencyCode: order.totalMinor.currency.code,
              taxLabel: order.tax.label,
              taxBasisPoints: order.tax.basisPoints,
              subtotalMinor: order.subtotalMinor.minor,
              discountMode: order.discountMode,
              discountMinor: order.discountMinor.minor,
              netTaxableMinor: order.netTaxableMinor.minor,
              taxMinor: order.taxMinor.minor,
              cashRoundingMinor: order.cashRoundingMinor.minor,
              mdrMinor: order.mdrMinor.minor,
              depositPaidMinor: Value<int?>(order.depositPaidMinor?.minor),
              totalMinor: order.totalMinor.minor,
              refundableRemainingMinor: order.refundableRemainingMinor.minor,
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
                currencyCode: item.unitPriceMinor.currency.code,
                unitPriceMinor: item.unitPriceMinor.minor,
                quantity: item.quantity,
                lineTotalMinor: item.lineTotalMinor.minor,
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
  Future<void> markOrderPaid(domain.Order order) => _finishLockedOrder(order, OrderStatus.paid);

  @override
  Future<void> cancelLockedOrder(domain.Order order) =>
      _finishLockedOrder(order, OrderStatus.cancelled);

  Future<void> _finishLockedOrder(domain.Order order, OrderStatus status) async {
    final updatedRows =
        await (_db.update(_db.orders)..where(
              (t) =>
                  t.id.equals(order.id) &
                  t.status.equalsValue(OrderStatus.locked) &
                  t.version.equals(order.version - 1),
            ))
            .write(
              OrdersCompanion(
                status: Value<OrderStatus>(status),
                version: Value<int>(order.version),
                updatedAtServerMs: Value<int>(order.updatedAtServerMs),
              ),
            );
    if (updatedRows == 0) {
      throw OrderNotLockedException(
        'Order ${order.id} is not locked at version ${order.version - 1}.',
      );
    }
  }

  @override
  Future<List<String>> getOpenSplitOrderIds() async {
    final legCount = _db.paymentLegs.id.count();
    final rows =
        await (_db.selectOnly(_db.orders).join(<Join<HasResultSet, dynamic>>[
                innerJoin(
                  _db.paymentLegs,
                  _db.paymentLegs.orderId.equalsExp(_db.orders.id),
                  useColumns: false,
                ),
              ])
              ..addColumns(<Expression<Object>>[_db.orders.id])
              ..where(_db.orders.status.equalsValue(OrderStatus.locked))
              ..groupBy(<Expression<Object>>[_db.orders.id], having: legCount.isBiggerThanValue(1)))
            .get();
    return rows.map((row) => row.read(_db.orders.id)).nonNulls.toList(growable: false);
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
    return _mapOrder(row, await _currencies.byCode(row.currencyCode));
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
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapOrder);
  }

  @override
  Future<List<domain.Order>> getCompletedOrders(String shiftId) async {
    final rows =
        await (_db.select(_db.orders)
              ..where(
                (t) =>
                    t.shiftId.equals(shiftId) &
                    t.status.isInValues(<OrderStatus>[
                      OrderStatus.paid,
                      OrderStatus.partiallyRefunded,
                      OrderStatus.voided,
                    ]),
              )
              ..orderBy(<OrderClauseGenerator<$OrdersTable>>[
                (t) => OrderingTerm.desc(t.createdAtServerMs),
                (t) => OrderingTerm.desc(t.id),
              ]))
            .get();
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapOrder);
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
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapPaymentLeg);
  }

  @override
  Future<List<domain.PaymentLeg>> getPaidLegsInBatch(int batchNumber) async {
    final query =
        _db.select(_db.paymentLegs).join(<Join<HasResultSet, dynamic>>[
            innerJoin(
              _db.orders,
              _db.orders.id.equalsExp(_db.paymentLegs.orderId),
              useColumns: false,
            ),
            innerJoin(
              _db.shiftSessions,
              _db.shiftSessions.id.equalsExp(_db.orders.shiftId),
              useColumns: false,
            ),
          ])
          ..where(
            _db.shiftSessions.batchNumber.equals(batchNumber) &
                _db.paymentLegs.fsmState.isInValues(<PaymentLegState>[
                  PaymentLegState.paid,
                  PaymentLegState.settled,
                ]),
          )
          ..orderBy(<OrderingTerm>[
            OrderingTerm.asc(_db.paymentLegs.createdAtServerMs),
            OrderingTerm.asc(_db.paymentLegs.id),
          ]);
    final rows = await query.map((row) => row.readTable(_db.paymentLegs)).get();
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapPaymentLeg);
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
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapPaymentLeg);
  }

  @override
  Future<void> updatePaymentLeg(domain.PaymentLeg leg) async {
    await (_db.update(_db.paymentLegs)..where((t) => t.id.equals(leg.id))).write(
      PaymentLegsCompanion(
        cashTenderedMinor: Value<int?>(leg.cashTenderedMinor?.minor),
        cashChangeMinor: Value<int?>(leg.cashChangeMinor?.minor),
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
                (t) => OrderingTerm.asc(t.rowId),
              ]))
            .get();
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapLedgerEntry);
  }

  @override
  Future<void> applyRefundWithOcc({
    required domain.RefundRecord refund,
    required int expectedVersion,
  }) async {
    if (!refund.amountMinor.isPositive) {
      throw ArgumentError.value(refund.amountMinor, 'refund.amountMinor', 'must be positive');
    }

    await _db.transaction(() async {
      final earlier = await _reversalByKey(refund.idempotencyKey);
      if (earlier != null) {
        if (earlier.orderId == refund.orderId &&
            earlier.paymentLegId == refund.paymentLegId &&
            earlier.amountMinor == refund.amountMinor) {
          return;
        }
        throw ReversalRejectedException(
          'Refund key ${refund.idempotencyKey} was already used for another refund.',
        );
      }
      final target =
          await (_db.select(_db.orders)
                ..where(
                  (t) =>
                      t.id.equals(refund.orderId) &
                      t.status.isInValues(const <OrderStatus>[
                        OrderStatus.paid,
                        OrderStatus.partiallyRefunded,
                      ]) &
                      t.refundableRemainingMinor.isBiggerOrEqualValue(refund.amountMinor.minor) &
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

      final batch = OrderReversalJournal(
        await getLedgerEntriesForOrder(refund.orderId),
      ).buildRefund(refund);
      final nextRemaining = target.refundableRemainingMinor - refund.amountMinor.minor;
      final nextStatus = nextRemaining == 0 ? OrderStatus.voided : OrderStatus.partiallyRefunded;

      final updatedRows =
          await (_db.update(_db.orders)..where(
                (t) =>
                    t.id.equals(refund.orderId) &
                    t.refundableRemainingMinor.isBiggerOrEqualValue(refund.amountMinor.minor) &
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

      await _insertRefundRecord(refund);
      await appendLedgerBatch(batch.entries);
    });
  }

  @override
  Future<void> commitReversalRequest({
    required domain.ExceptionEvent request,
    required int expectedVersion,
  }) => _db.transaction(() async {
    final orderId = request.orderId;
    final order = orderId == null ? null : await getOrderById(orderId);
    final canReverse =
        order != null &&
        order.version == expectedVersion &&
        (order.status == OrderStatus.paid || order.status == OrderStatus.partiallyRefunded) &&
        request.amountMinor <= order.refundableRemainingMinor;
    if (!canReverse) {
      throw ConcurrentRefundException('Order $orderId changed after version $expectedVersion.');
    }
    await saveExceptionEvent(request);
  });

  @override
  Future<void> applyVoidWithOcc({
    required OrderVoid orderVoid,
    required int expectedVersion,
  }) async {
    await _db.transaction(() async {
      final order = await getOrderById(orderVoid.orderId);
      if (order == null) {
        throw ConcurrentRefundException('Order ${orderVoid.orderId} does not exist.');
      }
      final legs = await getLegsForOrder(order.id);
      for (final key in <String>[
        for (final leg in legs) _voidKey(orderVoid, leg.id),
        _voidKey(orderVoid, null),
      ]) {
        if ((await _reversalByKey(key))?.orderId == order.id) {
          return;
        }
      }
      if (order.status != OrderStatus.paid || order.version != expectedVersion) {
        throw ConcurrentRefundException(
          'Order ${order.id} is not paid at version $expectedVersion.',
        );
      }
      final shiftId = order.shiftId;
      final shift = shiftId == null
          ? null
          : await (_db.select(
              _db.shiftSessions,
            )..where((t) => t.id.equals(shiftId))).getSingleOrNull();
      if (shift?.batchStatus != BatchStatus.open) {
        throw ReversalRejectedException('Order ${order.id} is not in an open batch.');
      }

      final paidLegs = legs
          .where((leg) => leg.fsmState == PaymentLegState.paid)
          .toList(growable: false);
      final credit = order.depositPaidMinor;
      final reversals = <domain.RefundRecord>[
        for (final leg in paidLegs) _voidRecord(orderVoid, leg.id, leg.amountMinor),
        if (credit != null && credit.isPositive) _voidRecord(orderVoid, null, credit),
      ];
      if (reversals.isNotEmpty) {
        final entries = await getLedgerEntriesForOrder(order.id);
        await appendLedgerBatch(OrderReversalJournal(entries).buildVoid(orderVoid).entries);
      }
      for (final reversal in reversals) {
        await _insertRefundRecord(reversal);
      }
      for (final leg in paidLegs) {
        await updatePaymentLeg(
          PaymentLegFsm.applyTransition(
            leg: leg,
            next: PaymentLegState.reversed,
            incomingSeq: leg.serverEventSeq + 1,
            updatedAtServerMs: orderVoid.createdAtServerMs,
            batchStatus: BatchStatus.open,
          ),
        );
      }
      await (_db.update(_db.orders)..where((t) => t.id.equals(order.id))).write(
        OrdersCompanion(
          refundableRemainingMinor: const Value<int>(0),
          version: Value<int>(expectedVersion + 1),
          status: const Value<OrderStatus>(OrderStatus.voided),
          updatedAtServerMs: Value<int>(orderVoid.createdAtServerMs),
        ),
      );
    });
  }

  static String _voidKey(OrderVoid orderVoid, String? paymentLegId) =>
      '${orderVoid.idempotencyKey}:${paymentLegId ?? 'credit'}';

  static domain.RefundRecord _voidRecord(OrderVoid orderVoid, String? legId, Money amountMinor) =>
      domain.RefundRecord(
        id: '${orderVoid.id}:${legId ?? 'credit'}',
        orderId: orderVoid.orderId,
        paymentLegId: legId,
        idempotencyKey: _voidKey(orderVoid, legId),
        amountMinor: amountMinor,
        reasonCode: orderVoid.reasonCode,
        authorizedBySupervisorId: orderVoid.authorizedBySupervisorId,
        gatewayRefundRef: orderVoid.gatewayRefsByLegId[legId],
        createdAtServerMs: orderVoid.createdAtServerMs,
      );

  Future<domain.RefundRecord?> _reversalByKey(String idempotencyKey) async {
    final row = await (_db.select(
      _db.refundRecords,
    )..where((t) => t.idempotencyKey.equals(idempotencyKey))).getSingleOrNull();
    return row == null ? null : refundFromRow(row, await _currencies.byCode(row.currencyCode));
  }

  static domain.RefundRecord refundFromRow(RefundRecordRow row, Currency currency) =>
      domain.RefundRecord(
        id: row.id,
        orderId: row.orderId,
        paymentLegId: row.paymentLegId,
        idempotencyKey: row.idempotencyKey,
        amountMinor: Money(row.amountMinor, currency),
        reasonCode: row.reasonCode,
        authorizedBySupervisorId: row.authorizedBySupervisorId,
        gatewayRefundRef: row.gatewayRefundRef,
        createdAtServerMs: row.createdAtServerMs,
      );

  Future<void> _insertRefundRecord(domain.RefundRecord refund) => _db
      .into(_db.refundRecords)
      .insert(
        RefundRecordsCompanion.insert(
          id: refund.id,
          orderId: refund.orderId,
          paymentLegId: Value<String?>(refund.paymentLegId),
          idempotencyKey: refund.idempotencyKey,
          currencyCode: refund.amountMinor.currency.code,
          amountMinor: refund.amountMinor.minor,
          reasonCode: refund.reasonCode,
          authorizedBySupervisorId: refund.authorizedBySupervisorId,
          gatewayRefundRef: Value<String?>(refund.gatewayRefundRef),
          createdAtServerMs: refund.createdAtServerMs,
        ),
      );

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
    final settings = await requireMoneySettings();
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
      cumulativeExposureMinor: Money(aggRow.read(exposureExp) ?? 0, settings.currency),
      cardAttemptsLastHour: cardAttemptsLastHour,
    );
  }

  Future<void> assertOfflineEligible({
    required Money amountMinor,
    required String? maskedCardHash,
    required int ttlMs,
    required int nowMonotonicMs,
  }) async {
    final settings = await requireMoneySettings();
    if (amountMinor > settings.offlineMaxSingleTicket) {
      throw OfflineCapExceededException(
        'Single ticket $amountMinor exceeds ${settings.offlineMaxSingleTicket} offline cap.',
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
    final projectedExposure = snapshot.cumulativeExposureMinor + amountMinor;
    if (projectedExposure > settings.offlineMaxCumulativeExposure) {
      throw OfflineCapExceededException(
        'Cumulative exposure $projectedExposure exceeds '
        '${settings.offlineMaxCumulativeExposure}.',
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
            currencyCode: event.amountMinor.currency.code,
            amountMinor: event.amountMinor.minor,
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
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapExceptionEvent);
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
            currencyCode: reconciliation.cardWalTotalMinor.currency.code,
            cardWalTotalMinor: reconciliation.cardWalTotalMinor.minor,
            cardEdcTotalMinor: reconciliation.cardEdcTotalMinor.minor,
            cardAcquirerTotalMinor: reconciliation.cardAcquirerTotalMinor.minor,
            cardVarianceMinor: reconciliation.cardVarianceMinor.minor,
            qrisWalletWalTotalMinor: reconciliation.qrisWalletWalTotalMinor.minor,
            qrisWalletAcquirerTotalMinor: reconciliation.qrisWalletAcquirerTotalMinor.minor,
            qrisWalletVarianceMinor: reconciliation.qrisWalletVarianceMinor.minor,
            expectedCashMinor: reconciliation.expectedCashMinor.minor,
            countedCashMinor: reconciliation.countedCashMinor.minor,
            cashVarianceMinor: reconciliation.cashVarianceMinor.minor,
            overrideReasonCode: Value<StructuredReasonCode?>(reconciliation.overrideReasonCode),
            approvedBySupervisorId: Value<String?>(reconciliation.approvedBySupervisorId),
            auditPackHash: reconciliation.auditPackHash,
            closedAtServerMs: reconciliation.closedAtServerMs,
          ),
        );
  }

  @override
  Future<void> settleShift({
    required domain.ShiftSession shift,
    required domain.EodReconciliation reconciliation,
  }) => _db.transaction(() async {
    await saveEodReconciliation(reconciliation);
    await saveShiftSession(shift);
    for (final leg in await getPaidLegsInBatch(shift.batchNumber)) {
      if (leg.fsmState == PaymentLegState.paid) {
        await updatePaymentLeg(
          leg.copyWith(
            fsmState: PaymentLegState.settled,
            fsmRank: PaymentLegState.settled.rank,
            updatedAtServerMs: shift.closedAtServerMs,
          ),
        );
      }
    }
  });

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
    final currency = await _currencies.byCode(row.currencyCode);
    return domain.EodReconciliation(
      id: row.id,
      shiftId: row.shiftId,
      batchNumber: row.batchNumber,
      cardWalTotalMinor: Money(row.cardWalTotalMinor, currency),
      cardEdcTotalMinor: Money(row.cardEdcTotalMinor, currency),
      cardAcquirerTotalMinor: Money(row.cardAcquirerTotalMinor, currency),
      cardVarianceMinor: Money(row.cardVarianceMinor, currency),
      qrisWalletWalTotalMinor: Money(row.qrisWalletWalTotalMinor, currency),
      qrisWalletAcquirerTotalMinor: Money(row.qrisWalletAcquirerTotalMinor, currency),
      qrisWalletVarianceMinor: Money(row.qrisWalletVarianceMinor, currency),
      expectedCashMinor: Money(row.expectedCashMinor, currency),
      countedCashMinor: Money(row.countedCashMinor, currency),
      cashVarianceMinor: Money(row.cashVarianceMinor, currency),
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
            currencyCode: leg.amountMinor.currency.code,
            amountMinor: leg.amountMinor.minor,
            cashTenderedMinor: Value<int?>(leg.cashTenderedMinor?.minor),
            cashChangeMinor: Value<int?>(leg.cashChangeMinor?.minor),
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
            paymentLegId: Value<String?>(entry.paymentLegId),
            accountCode: entry.accountCode,
            currencyCode: entry.debitMinor.currency.code,
            debitMinor: entry.debitMinor.minor,
            creditMinor: entry.creditMinor.minor,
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
    final currency = entries.first.debitMinor.currency;
    var totalDebit = Money.zero(currency);
    var totalCredit = Money.zero(currency);
    for (final entry in entries) {
      totalDebit += entry.debitMinor;
      totalCredit += entry.creditMinor;
    }
    if (totalDebit != totalCredit) {
      throw UnbalancedLedgerBatchException('Ledger batch DR ($totalDebit) != CR ($totalCredit).');
    }
  }

  static domain.ShiftSession shiftFromRow(ShiftSessionRow row, Currency currency) {
    return domain.ShiftSession(
      id: row.id,
      terminalId: row.terminalId,
      batchNumber: row.batchNumber,
      batchStatus: row.batchStatus,
      ownerOperatorId: row.ownerOperatorId,
      activeOperatorId: row.activeOperatorId,
      openingFloatMinor: Money(row.openingFloatMinor, currency),
      status: row.status,
      openedAtServerMs: row.openedAtServerMs,
      openedAtMonotonicMs: row.openedAtMonotonicMs,
      closedAtServerMs: row.closedAtServerMs,
    );
  }

  domain.Order _mapOrder(OrderRow row, Currency currency) {
    return domain.Order(
      id: row.id,
      receiptNumber: row.receiptNumber,
      shiftId: row.shiftId,
      resellerId: row.resellerId,
      resellerBooking: _decodeBooking(row.resellerBookingJson, currency),
      operatorId: row.operatorId,
      note: row.note,
      subtotalMinor: Money(row.subtotalMinor, currency),
      discountMode: row.discountMode,
      discountMinor: Money(row.discountMinor, currency),
      netTaxableMinor: Money(row.netTaxableMinor, currency),
      tax: TaxRule(label: row.taxLabel, basisPoints: row.taxBasisPoints),
      taxMinor: Money(row.taxMinor, currency),
      cashRoundingMinor: Money(row.cashRoundingMinor, currency),
      mdrMinor: Money(row.mdrMinor, currency),
      depositPaidMinor: switch (row.depositPaidMinor) {
        final deposit? => Money(deposit, currency),
        null => null,
      },
      totalMinor: Money(row.totalMinor, currency),
      refundableRemainingMinor: Money(row.refundableRemainingMinor, currency),
      status: row.status,
      version: row.version,
      createdAtServerMs: row.createdAtServerMs,
      updatedAtServerMs: row.updatedAtServerMs,
    );
  }

  static String? _encodeBooking(ResellerBookingRequest? booking) =>
      booking == null ? null : jsonEncode(booking.toJson());

  static ResellerBookingRequest? _decodeBooking(String? raw, Currency currency) => raw == null
      ? null
      : ResellerBookingRequest.fromJson(jsonDecode(raw) as Map<String, Object?>, currency);

  domain.PaymentLeg _mapPaymentLeg(PaymentLegRow row, Currency currency) {
    return domain.PaymentLeg(
      id: row.id,
      orderId: row.orderId,
      legIndex: row.legIndex,
      idempotencyKey: row.idempotencyKey,
      tenderType: row.tenderType,
      amountMinor: Money(row.amountMinor, currency),
      cashTenderedMinor: row.cashTenderedMinor == null
          ? null
          : Money(row.cashTenderedMinor!, currency),
      cashChangeMinor: row.cashChangeMinor == null ? null : Money(row.cashChangeMinor!, currency),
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

  domain.LedgerEntry _mapLedgerEntry(LedgerEntryRow row, Currency currency) {
    return domain.LedgerEntry(
      id: row.id,
      journalBatchId: row.journalBatchId,
      orderId: row.orderId,
      paymentLegId: row.paymentLegId,
      accountCode: row.accountCode,
      debitMinor: Money(row.debitMinor, currency),
      creditMinor: Money(row.creditMinor, currency),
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

  domain.ExceptionEvent _mapExceptionEvent(ExceptionEventRow row, Currency currency) {
    return domain.ExceptionEvent(
      id: row.id,
      type: row.type,
      orderId: row.orderId,
      paymentLegId: row.paymentLegId,
      gatewayRef: row.gatewayRef,
      amountMinor: Money(row.amountMinor, currency),
      latencyDeltaMs: row.latencyDeltaMs,
      status: row.status,
      reasonCode: row.reasonCode,
      resolvedBySupervisorId: row.resolvedBySupervisorId,
      createdAtServerMs: row.createdAtServerMs,
      resolvedAtServerMs: row.resolvedAtServerMs,
    );
  }
}
