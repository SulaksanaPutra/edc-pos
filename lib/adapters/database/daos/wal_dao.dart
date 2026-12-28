import 'package:drift/drift.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/product_category.dart';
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
import 'package:pos/ports/wal_repository_port.dart';

class WalDao {
  WalDao(this._db);

  final DatabaseConnectionUser _db;

  Future<TerminalConfig?> getTerminalConfig() async {
    final row = await _db.customSelect('SELECT * FROM terminal_configs LIMIT 1').getSingleOrNull();
    if (row == null) {
      return null;
    }
    return TerminalConfig(
      terminalId: row.read<String>('terminal_id'),
      storeName: row.read<String>('store_name'),
      branchCode: row.read<String>('branch_code'),
      registerLabel: row.read<String>('register_label'),
      defaultFloatMinor: row.read<int>('default_float_minor'),
      inventoryTrackingEnabled: row.read<int>('inventory_tracking_enabled') != 0,
    );
  }

  Future<void> insertTerminalConfigIfAbsent(TerminalConfig config) async {
    await _db.customInsert(
      'INSERT OR IGNORE INTO terminal_configs ( '
      'terminal_id, store_name, branch_code, register_label, '
      'default_float_minor, inventory_tracking_enabled'
      ' ) VALUES (?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(config.terminalId),
        Variable.withString(config.storeName),
        Variable.withString(config.branchCode),
        Variable.withString(config.registerLabel),
        Variable.withInt(config.defaultFloatMinor),
        Variable.withInt(config.inventoryTrackingEnabled ? 1 : 0),
      ],
    );
  }

  Future<List<Operator>> getActiveOperators() async {
    final rows = await _db
        .customSelect('SELECT * FROM operators WHERE is_active = 1 ORDER BY display_name ASC')
        .get();
    return rows
        .map(
          (row) => Operator(
            id: row.read<String>('id'),
            displayName: row.read<String>('display_name'),
            shortName: row.read<String>('short_name'),
            role: OperatorRole.fromWireValue(row.read<String>('role')),
            pinHash: row.read<String>('pin_hash'),
            isActive: row.read<int>('is_active') != 0,
          ),
        )
        .toList();
  }

  Future<void> insertOperatorIfAbsent(Operator operator) async {
    await _db.customInsert(
      'INSERT OR IGNORE INTO operators ( '
      'id, display_name, short_name, role, pin_hash, is_active'
      ' ) VALUES (?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(operator.id),
        Variable.withString(operator.displayName),
        Variable.withString(operator.shortName),
        Variable.withString(operator.role.wireValue),
        Variable.withString(operator.pinHash),
        Variable.withInt(operator.isActive ? 1 : 0),
      ],
    );
  }

  Future<List<ProductCategory>> getActiveCatalogCategories() async {
    final rows = await _db.customSelect('SELECT * FROM catalog_categories ORDER BY name').get();
    return rows
        .map((row) => ProductCategory(id: row.read<String>('id'), name: row.read<String>('name')))
        .toList();
  }

  Future<void> insertCatalogCategoryIfAbsent(ProductCategory category) async {
    await _db.customInsert(
      'INSERT OR IGNORE INTO catalog_categories (id, name) VALUES (?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(category.id),
        Variable.withString(category.name),
      ],
    );
  }

  Future<List<CatalogItem>> getActiveCatalogItems() async {
    final rows = await _db
        .customSelect('SELECT * FROM catalog_items WHERE is_active = 1 ORDER BY category_name, sku')
        .get();
    return rows
        .map(
          (row) => CatalogItem(
            id: row.read<String>('id'),
            sku: row.read<String>('sku'),
            name: row.read<String>('name'),
            categoryId: row.read<String>('category_id'),
            categoryName: row.read<String>('category_name'),
            unitPriceMinor: row.read<int>('unit_price_minor'),
            thumbnailUrl: row.readNullable<String>('thumbnail_url'),
            stockCount: row.readNullable<int>('stock_count'),
            isActive: row.read<int>('is_active') != 0,
          ),
        )
        .toList();
  }

  Future<void> insertCatalogItemIfAbsent(CatalogItem item) async {
    await _db.customInsert(
      'INSERT OR IGNORE INTO catalog_items ( '
      'id, sku, name, category_id, category_name, unit_price_minor, thumbnail_url, stock_count, is_active'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(item.id),
        Variable.withString(item.sku),
        Variable.withString(item.name),
        Variable.withString(item.categoryId),
        Variable.withString(item.categoryName),
        Variable.withInt(item.unitPriceMinor),
        Variable<String>(item.thumbnailUrl),
        Variable<int>(item.stockCount),
        Variable.withInt(item.isActive ? 1 : 0),
      ],
    );
  }

  Future<ShiftSession?> getActiveShift() async {
    final row = await _db
        .customSelect(
          "SELECT * FROM shift_sessions WHERE status IN ('OPEN', 'LOCKED') "
          'ORDER BY opened_at_server_ms DESC LIMIT 1',
        )
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return _mapShift(row);
  }

  Future<void> saveShiftSession(ShiftSession shift) async {
    await _db.transaction(() async {
      if (shift.status == ShiftStatus.open || shift.status == ShiftStatus.locked) {
        final conflicting = await _db
            .customSelect(
              'SELECT id FROM shift_sessions '
              "WHERE terminal_id = ? AND status IN ('OPEN', 'LOCKED') AND id != ? LIMIT 1",
              variables: <Variable<Object>>[
                Variable.withString(shift.terminalId),
                Variable.withString(shift.id),
              ],
            )
            .getSingleOrNull();
        if (conflicting != null) {
          throw SingleActiveShiftException(
            'Terminal ${shift.terminalId} already has an active shift (${conflicting.read<String>('id')}).',
          );
        }
      }

      await _db.customInsert(
        'INSERT INTO shift_sessions ( '
        'id, terminal_id, batch_number, batch_status, owner_operator_id, '
        'active_operator_id, opening_float_minor, status, opened_at_server_ms, '
        'opened_at_monotonic_ms, closed_at_server_ms'
        ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) '
        'ON CONFLICT(id) DO UPDATE SET '
        'batch_status = excluded.batch_status, '
        'active_operator_id = excluded.active_operator_id, '
        'status = excluded.status, '
        'closed_at_server_ms = excluded.closed_at_server_ms',
        variables: <Variable<Object>>[
          Variable.withString(shift.id),
          Variable.withString(shift.terminalId),
          Variable.withInt(shift.batchNumber),
          Variable.withString(shift.batchStatus.wireValue),
          Variable.withString(shift.ownerOperatorId),
          Variable.withString(shift.activeOperatorId),
          Variable.withInt(shift.openingFloatMinor),
          Variable.withString(shift.status.wireValue),
          Variable.withInt(shift.openedAtServerMs),
          Variable.withInt(shift.openedAtMonotonicMs),
          Variable<int>(shift.closedAtServerMs),
        ],
      );
    });
  }

  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) async {
    await _db.transaction(() async {
      await _db.customInsert(
        'INSERT INTO orders ( '
        'id, receipt_number, shift_id, operator_id, note, subtotal_minor, '
        'discount_mode, discount_minor, net_taxable_minor, tax_minor, '
        'cash_rounding_minor, mdr_minor, total_minor, refundable_remaining_minor, '
        'status, version, created_at_server_ms, updated_at_server_ms'
        ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: <Variable<Object>>[
          Variable.withString(order.id),
          Variable.withString(order.receiptNumber),
          Variable.withString(order.shiftId),
          Variable.withString(order.operatorId),
          Variable<String>(order.note),
          Variable.withInt(order.subtotalMinor),
          Variable.withString(order.discountMode.wireValue),
          Variable.withInt(order.discountMinor),
          Variable.withInt(order.netTaxableMinor),
          Variable.withInt(order.taxMinor),
          Variable.withInt(order.cashRoundingMinor),
          Variable.withInt(order.mdrMinor),
          Variable.withInt(order.totalMinor),
          Variable.withInt(order.refundableRemainingMinor),
          Variable.withString(order.status.wireValue),
          Variable.withInt(order.version),
          Variable.withInt(order.createdAtServerMs),
          Variable.withInt(order.updatedAtServerMs),
        ],
      );

      for (final item in lineItems) {
        await _db.customInsert(
          'INSERT INTO order_line_items ( '
          'id, order_id, catalog_item_id, sku, name, unit_price_minor, '
          'quantity, line_total_minor, custom_note'
          ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
          variables: <Variable<Object>>[
            Variable.withString(item.id),
            Variable.withString(item.orderId),
            Variable<String>(item.catalogItemId),
            Variable.withString(item.sku),
            Variable.withString(item.name),
            Variable.withInt(item.unitPriceMinor),
            Variable.withInt(item.quantity),
            Variable.withInt(item.lineTotalMinor),
            Variable<String>(item.customNote),
          ],
        );
      }

      for (final leg in legs) {
        await _insertPaymentLeg(leg);
      }
    });
  }

  Future<Order?> getOrderById(String orderId) async {
    final row = await _db
        .customSelect(
          'SELECT * FROM orders WHERE id = ? LIMIT 1',
          variables: <Variable<Object>>[Variable.withString(orderId)],
        )
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return _mapOrder(row);
  }

  Future<List<Order>> getHeldOrders(String shiftId) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM orders '
          "WHERE shift_id = ? AND status = 'draft' AND note IS NOT NULL "
          'ORDER BY created_at_server_ms ASC',
          variables: <Variable<Object>>[Variable.withString(shiftId)],
        )
        .get();
    return rows.map(_mapOrder).toList();
  }

  Future<List<PaymentLeg>> getLegsForOrder(String orderId) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM payment_legs WHERE order_id = ? ORDER BY leg_index ASC',
          variables: <Variable<Object>>[Variable.withString(orderId)],
        )
        .get();
    return rows.map(_mapPaymentLeg).toList();
  }

  Future<List<PaymentLeg>> getUnresolvedLegs() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM payment_legs '
          "WHERE fsm_state IN ('INITIATED', 'IN_FLIGHT', 'HELD', 'UNKNOWN_TIMEOUT', 'COMPENSATING') "
          'ORDER BY created_at_server_ms ASC',
        )
        .get();
    return rows.map(_mapPaymentLeg).toList();
  }

  Future<void> updatePaymentLeg(PaymentLeg leg) async {
    await _db.customUpdate(
      'UPDATE payment_legs SET '
      'cash_tendered_minor = ?, cash_change_minor = ?, fsm_state = ?, '
      'fsm_rank = ?, server_event_seq = ?, edc_reference = ?, approval_code = ?, '
      'masked_pan = ?, card_token_hash = ?, gateway_intent_id = ?, batch_id = ?, '
      'print_count = ?, expires_at_monotonic_ms = ?, updated_at_server_ms = ? '
      'WHERE id = ?',
      variables: <Variable<Object>>[
        Variable<int>(leg.cashTenderedMinor),
        Variable<int>(leg.cashChangeMinor),
        Variable.withString(leg.fsmState.wireValue),
        Variable.withInt(leg.fsmRank),
        Variable.withInt(leg.serverEventSeq),
        Variable<String>(leg.edcReference),
        Variable<String>(leg.approvalCode),
        Variable<String>(leg.maskedPan),
        Variable<String>(leg.cardTokenHash),
        Variable<String>(leg.gatewayIntentId),
        Variable<String>(leg.batchId),
        Variable.withInt(leg.printCount),
        Variable<int>(leg.expiresAtMonotonicMs),
        Variable.withInt(leg.updatedAtServerMs),
        Variable.withString(leg.id),
      ],
    );
  }

  Future<void> appendLedgerBatch(List<LedgerEntry> entries) async {
    _validateBalancedLedgerBatch(entries);
    await _db.transaction(() async {
      for (final entry in entries) {
        await _insertLedgerEntry(entry);
      }
    });
  }

  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM ledger_entries WHERE order_id = ? ORDER BY created_at_server_ms ASC, id ASC',
          variables: <Variable<Object>>[Variable.withString(orderId)],
        )
        .get();
    return rows.map(_mapLedgerEntry).toList();
  }

  Future<void> applyRefundWithOcc({
    required RefundRecord refund,
    required int expectedVersion,
    required List<LedgerEntry> ledgerEntries,
  }) async {
    if (refund.amountMinor <= 0) {
      throw ArgumentError.value(refund.amountMinor, 'refund.amountMinor', 'must be positive');
    }
    _validateBalancedLedgerBatch(ledgerEntries);

    await _db.transaction(() async {
      final updatedRows = await _db.customUpdate(
        'UPDATE orders SET '
        'refundable_remaining_minor = refundable_remaining_minor - ?, '
        'version = version + 1, '
        "status = CASE WHEN refundable_remaining_minor - ? = 0 THEN 'voided' ELSE 'partiallyRefunded' END, "
        'updated_at_server_ms = ? '
        'WHERE id = ? AND refundable_remaining_minor >= ? AND version = ?',
        variables: <Variable<Object>>[
          Variable.withInt(refund.amountMinor),
          Variable.withInt(refund.amountMinor),
          Variable.withInt(refund.createdAtServerMs),
          Variable.withString(refund.orderId),
          Variable.withInt(refund.amountMinor),
          Variable.withInt(expectedVersion),
        ],
      );

      if (updatedRows == 0) {
        throw ConcurrentRefundException(
          'Stale version $expectedVersion or insufficient balance for refund '
          '${refund.amountMinor} on order ${refund.orderId}.',
        );
      }

      await _db.customInsert(
        'INSERT INTO refund_records ( '
        'id, order_id, payment_leg_id, idempotency_key, amount_minor, '
        'reason_code, authorized_by_supervisor_id, gateway_refund_ref, created_at_server_ms'
        ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
        variables: <Variable<Object>>[
          Variable.withString(refund.id),
          Variable.withString(refund.orderId),
          Variable.withString(refund.paymentLegId),
          Variable.withString(refund.idempotencyKey),
          Variable.withInt(refund.amountMinor),
          Variable.withString(refund.reasonCode.wireValue),
          Variable.withString(refund.authorizedBySupervisorId),
          Variable.withString(refund.gatewayRefundRef),
          Variable.withInt(refund.createdAtServerMs),
        ],
      );

      for (final entry in ledgerEntries) {
        await _insertLedgerEntry(entry);
      }
    });
  }

  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {
    await _db.customInsert(
      'INSERT INTO offline_queue_items ( '
      'id, payment_leg_id, payload_json, masked_card_hash, queued_at_monotonic_ms, '
      'ttl_ms, retry_count, replay_status, last_error'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(item.id),
        Variable.withString(item.paymentLegId),
        Variable.withString(item.payloadJson),
        Variable<String>(item.maskedCardHash),
        Variable.withInt(item.queuedAtMonotonicMs),
        Variable.withInt(item.ttlMs),
        Variable.withInt(item.retryCount),
        Variable.withString(item.replayStatus.wireValue),
        Variable<String>(item.lastError),
      ],
    );
  }

  Future<List<OfflineQueueItem>> getOfflineQueue() async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM offline_queue_items ORDER BY queued_at_monotonic_ms ASC, id ASC',
        )
        .get();
    return rows.map(_mapOfflineQueueItem).toList();
  }

  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) async {
    final aggRow = await _db
        .customSelect(
          'SELECT COUNT(oq.id) AS queued_count, '
          'COALESCE(SUM(pl.amount_minor), 0) AS cumulative_exposure '
          'FROM offline_queue_items oq '
          'INNER JOIN payment_legs pl ON pl.id = oq.payment_leg_id '
          "WHERE oq.replay_status = 'queued' "
          'AND (oq.queued_at_monotonic_ms + oq.ttl_ms) >= ?',
          variables: <Variable<Object>>[Variable.withInt(nowMonotonicMs)],
        )
        .getSingle();

    var cardAttemptsLastHour = 0;
    if (maskedCardHash != null && maskedCardHash.isNotEmpty) {
      final windowStartMs = nowMonotonicMs - PosInvariants.offlineCardVelocityWindowMs;
      final velocityRow = await _db
          .customSelect(
            'SELECT COUNT(id) AS attempts '
            'FROM offline_queue_items '
            'WHERE masked_card_hash = ? '
            "AND replay_status IN ('queued', 'syncing', 'settled') "
            'AND queued_at_monotonic_ms >= ? '
            'AND queued_at_monotonic_ms <= ?',
            variables: <Variable<Object>>[
              Variable.withString(maskedCardHash),
              Variable.withInt(windowStartMs),
              Variable.withInt(nowMonotonicMs),
            ],
          )
          .getSingle();
      cardAttemptsLastHour = velocityRow.read<int>('attempts');
    }

    return OfflineCapSnapshot(
      queuedCount: aggRow.read<int>('queued_count'),
      cumulativeExposureMinor: aggRow.read<int>('cumulative_exposure'),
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

  Future<void> saveExceptionEvent(ExceptionEvent event) async {
    await _db.customInsert(
      'INSERT INTO exception_events ( '
      'id, type, order_id, payment_leg_id, gateway_ref, amount_minor, '
      'latency_delta_ms, status, reason_code, resolved_by_supervisor_id, '
      'created_at_server_ms, resolved_at_server_ms'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?) '
      'ON CONFLICT(id) DO UPDATE SET '
      'status = excluded.status, '
      'reason_code = excluded.reason_code, '
      'resolved_by_supervisor_id = excluded.resolved_by_supervisor_id, '
      'resolved_at_server_ms = excluded.resolved_at_server_ms',
      variables: <Variable<Object>>[
        Variable.withString(event.id),
        Variable.withString(event.type.wireValue),
        Variable<String>(event.orderId),
        Variable<String>(event.paymentLegId),
        Variable.withString(event.gatewayRef),
        Variable.withInt(event.amountMinor),
        Variable<int>(event.latencyDeltaMs),
        Variable.withString(event.status.wireValue),
        Variable<String>(event.reasonCode?.wireValue),
        Variable<String>(event.resolvedBySupervisorId),
        Variable.withInt(event.createdAtServerMs),
        Variable<int>(event.resolvedAtServerMs),
      ],
    );
  }

  Future<List<ExceptionEvent>> getOpenExceptions() async {
    final rows = await _db
        .customSelect(
          "SELECT * FROM exception_events WHERE status = 'open' ORDER BY created_at_server_ms ASC",
        )
        .get();
    return rows.map(_mapExceptionEvent).toList();
  }

  Future<void> saveEodReconciliation(EodReconciliation reconciliation) async {
    await _db.customInsert(
      'INSERT INTO eod_reconciliations ( '
      'id, shift_id, batch_number, card_wal_total_minor, card_edc_total_minor, '
      'card_acquirer_total_minor, card_variance_minor, qris_wallet_wal_total_minor, '
      'qris_wallet_acquirer_total_minor, qris_wallet_variance_minor, '
      'expected_cash_minor, counted_cash_minor, cash_variance_minor, '
      'override_reason_code, approved_by_supervisor_id, audit_pack_hash, closed_at_server_ms'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(reconciliation.id),
        Variable.withString(reconciliation.shiftId),
        Variable.withInt(reconciliation.batchNumber),
        Variable.withInt(reconciliation.cardWalTotalMinor),
        Variable.withInt(reconciliation.cardEdcTotalMinor),
        Variable.withInt(reconciliation.cardAcquirerTotalMinor),
        Variable.withInt(reconciliation.cardVarianceMinor),
        Variable.withInt(reconciliation.qrisWalletWalTotalMinor),
        Variable.withInt(reconciliation.qrisWalletAcquirerTotalMinor),
        Variable.withInt(reconciliation.qrisWalletVarianceMinor),
        Variable.withInt(reconciliation.expectedCashMinor),
        Variable.withInt(reconciliation.countedCashMinor),
        Variable.withInt(reconciliation.cashVarianceMinor),
        Variable<String>(reconciliation.overrideReasonCode?.wireValue),
        Variable<String>(reconciliation.approvedBySupervisorId),
        Variable.withString(reconciliation.auditPackHash),
        Variable.withInt(reconciliation.closedAtServerMs),
      ],
    );
  }

  Future<EodReconciliation?> getLatestEodReconciliation() async {
    final rows = await _db
        .customSelect('SELECT * FROM eod_reconciliations ORDER BY closed_at_server_ms DESC LIMIT 1')
        .get();
    if (rows.isEmpty) {
      return null;
    }
    final row = rows.first;
    final reasonRaw = row.readNullable<String>('override_reason_code');
    return EodReconciliation(
      id: row.read<String>('id'),
      shiftId: row.read<String>('shift_id'),
      batchNumber: row.read<int>('batch_number'),
      cardWalTotalMinor: row.read<int>('card_wal_total_minor'),
      cardEdcTotalMinor: row.read<int>('card_edc_total_minor'),
      cardAcquirerTotalMinor: row.read<int>('card_acquirer_total_minor'),
      cardVarianceMinor: row.read<int>('card_variance_minor'),
      qrisWalletWalTotalMinor: row.read<int>('qris_wallet_wal_total_minor'),
      qrisWalletAcquirerTotalMinor: row.read<int>('qris_wallet_acquirer_total_minor'),
      qrisWalletVarianceMinor: row.read<int>('qris_wallet_variance_minor'),
      expectedCashMinor: row.read<int>('expected_cash_minor'),
      countedCashMinor: row.read<int>('counted_cash_minor'),
      cashVarianceMinor: row.read<int>('cash_variance_minor'),
      overrideReasonCode: reasonRaw == null ? null : StructuredReasonCode.fromWireValue(reasonRaw),
      approvedBySupervisorId: row.readNullable<String>('approved_by_supervisor_id'),
      auditPackHash: row.read<String>('audit_pack_hash'),
      closedAtServerMs: row.read<int>('closed_at_server_ms'),
    );
  }

  Future<void> _insertPaymentLeg(PaymentLeg leg) async {
    await _db.customInsert(
      'INSERT INTO payment_legs ( '
      'id, order_id, leg_index, idempotency_key, tender_type, amount_minor, '
      'cash_tendered_minor, cash_change_minor, fsm_state, fsm_rank, server_event_seq, '
      'edc_reference, approval_code, masked_pan, card_token_hash, gateway_intent_id, '
      'batch_id, print_count, expires_at_monotonic_ms, created_at_server_ms, updated_at_server_ms'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(leg.id),
        Variable.withString(leg.orderId),
        Variable.withInt(leg.legIndex),
        Variable.withString(leg.idempotencyKey),
        Variable.withString(leg.tenderType.wireValue),
        Variable.withInt(leg.amountMinor),
        Variable<int>(leg.cashTenderedMinor),
        Variable<int>(leg.cashChangeMinor),
        Variable.withString(leg.fsmState.wireValue),
        Variable.withInt(leg.fsmRank),
        Variable.withInt(leg.serverEventSeq),
        Variable<String>(leg.edcReference),
        Variable<String>(leg.approvalCode),
        Variable<String>(leg.maskedPan),
        Variable<String>(leg.cardTokenHash),
        Variable<String>(leg.gatewayIntentId),
        Variable<String>(leg.batchId),
        Variable.withInt(leg.printCount),
        Variable<int>(leg.expiresAtMonotonicMs),
        Variable.withInt(leg.createdAtServerMs),
        Variable.withInt(leg.updatedAtServerMs),
      ],
    );
  }

  Future<void> _insertLedgerEntry(LedgerEntry entry) async {
    await _db.customInsert(
      'INSERT INTO ledger_entries ( '
      'id, journal_batch_id, order_id, payment_leg_id, account_code, '
      'debit_minor, credit_minor, entry_type, entry_hash, created_at_server_ms'
      ' ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(entry.id),
        Variable.withString(entry.journalBatchId),
        Variable.withString(entry.orderId),
        Variable.withString(entry.paymentLegId),
        Variable.withString(entry.accountCode.code),
        Variable.withInt(entry.debitMinor),
        Variable.withInt(entry.creditMinor),
        Variable.withString(entry.entryType.wireValue),
        Variable.withString(entry.entryHash),
        Variable.withInt(entry.createdAtServerMs),
      ],
    );
  }

  void _validateBalancedLedgerBatch(List<LedgerEntry> entries) {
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

  ShiftSession _mapShift(QueryRow row) {
    return ShiftSession(
      id: row.read<String>('id'),
      terminalId: row.read<String>('terminal_id'),
      batchNumber: row.read<int>('batch_number'),
      batchStatus: BatchStatus.fromWireValue(row.read<String>('batch_status')),
      ownerOperatorId: row.read<String>('owner_operator_id'),
      activeOperatorId: row.read<String>('active_operator_id'),
      openingFloatMinor: row.read<int>('opening_float_minor'),
      status: ShiftStatus.fromWireValue(row.read<String>('status')),
      openedAtServerMs: row.read<int>('opened_at_server_ms'),
      openedAtMonotonicMs: row.read<int>('opened_at_monotonic_ms'),
      closedAtServerMs: row.readNullable<int>('closed_at_server_ms'),
    );
  }

  Order _mapOrder(QueryRow row) {
    return Order(
      id: row.read<String>('id'),
      receiptNumber: row.read<String>('receipt_number'),
      shiftId: row.read<String>('shift_id'),
      operatorId: row.read<String>('operator_id'),
      note: row.readNullable<String>('note'),
      subtotalMinor: row.read<int>('subtotal_minor'),
      discountMode: DiscountMode.fromWireValue(row.read<String>('discount_mode')),
      discountMinor: row.read<int>('discount_minor'),
      netTaxableMinor: row.read<int>('net_taxable_minor'),
      taxMinor: row.read<int>('tax_minor'),
      cashRoundingMinor: row.read<int>('cash_rounding_minor'),
      mdrMinor: row.read<int>('mdr_minor'),
      totalMinor: row.read<int>('total_minor'),
      refundableRemainingMinor: row.read<int>('refundable_remaining_minor'),
      status: OrderStatus.fromWireValue(row.read<String>('status')),
      version: row.read<int>('version'),
      createdAtServerMs: row.read<int>('created_at_server_ms'),
      updatedAtServerMs: row.read<int>('updated_at_server_ms'),
    );
  }

  PaymentLeg _mapPaymentLeg(QueryRow row) {
    return PaymentLeg(
      id: row.read<String>('id'),
      orderId: row.read<String>('order_id'),
      legIndex: row.read<int>('leg_index'),
      idempotencyKey: row.read<String>('idempotency_key'),
      tenderType: TenderType.fromWireValue(row.read<String>('tender_type')),
      amountMinor: row.read<int>('amount_minor'),
      cashTenderedMinor: row.readNullable<int>('cash_tendered_minor'),
      cashChangeMinor: row.readNullable<int>('cash_change_minor'),
      fsmState: PaymentLegState.fromWireValue(row.read<String>('fsm_state')),
      fsmRank: row.read<int>('fsm_rank'),
      serverEventSeq: row.read<int>('server_event_seq'),
      edcReference: row.readNullable<String>('edc_reference'),
      approvalCode: row.readNullable<String>('approval_code'),
      maskedPan: row.readNullable<String>('masked_pan'),
      cardTokenHash: row.readNullable<String>('card_token_hash'),
      gatewayIntentId: row.readNullable<String>('gateway_intent_id'),
      batchId: row.readNullable<String>('batch_id'),
      printCount: row.read<int>('print_count'),
      expiresAtMonotonicMs: row.readNullable<int>('expires_at_monotonic_ms'),
      createdAtServerMs: row.read<int>('created_at_server_ms'),
      updatedAtServerMs: row.read<int>('updated_at_server_ms'),
    );
  }

  LedgerEntry _mapLedgerEntry(QueryRow row) {
    return LedgerEntry(
      id: row.read<String>('id'),
      journalBatchId: row.read<String>('journal_batch_id'),
      orderId: row.read<String>('order_id'),
      paymentLegId: row.read<String>('payment_leg_id'),
      accountCode: AccountCode.fromCode(row.read<String>('account_code')),
      debitMinor: row.read<int>('debit_minor'),
      creditMinor: row.read<int>('credit_minor'),
      entryType: LedgerEntryType.fromWireValue(row.read<String>('entry_type')),
      entryHash: row.read<String>('entry_hash'),
      createdAtServerMs: row.read<int>('created_at_server_ms'),
    );
  }

  OfflineQueueItem _mapOfflineQueueItem(QueryRow row) {
    return OfflineQueueItem(
      id: row.read<String>('id'),
      paymentLegId: row.read<String>('payment_leg_id'),
      payloadJson: row.read<String>('payload_json'),
      maskedCardHash: row.readNullable<String>('masked_card_hash'),
      queuedAtMonotonicMs: row.read<int>('queued_at_monotonic_ms'),
      ttlMs: row.read<int>('ttl_ms'),
      retryCount: row.read<int>('retry_count'),
      replayStatus: OfflineReplayStatus.fromWireValue(row.read<String>('replay_status')),
      lastError: row.readNullable<String>('last_error'),
    );
  }

  ExceptionEvent _mapExceptionEvent(QueryRow row) {
    final reasonRaw = row.readNullable<String>('reason_code');
    return ExceptionEvent(
      id: row.read<String>('id'),
      type: ExceptionType.fromWireValue(row.read<String>('type')),
      orderId: row.readNullable<String>('order_id'),
      paymentLegId: row.readNullable<String>('payment_leg_id'),
      gatewayRef: row.read<String>('gateway_ref'),
      amountMinor: row.read<int>('amount_minor'),
      latencyDeltaMs: row.readNullable<int>('latency_delta_ms'),
      status: ExceptionStatus.fromWireValue(row.read<String>('status')),
      reasonCode: reasonRaw == null ? null : StructuredReasonCode.fromWireValue(reasonRaw),
      resolvedBySupervisorId: row.readNullable<String>('resolved_by_supervisor_id'),
      createdAtServerMs: row.read<int>('created_at_server_ms'),
      resolvedAtServerMs: row.readNullable<int>('resolved_at_server_ms'),
    );
  }
}
