import 'dart:async';

import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/ports/held_order_repository_port.dart';
import 'package:drift/drift.dart';

export 'package:aegistill_mpos/ports/held_order_repository_port.dart';

/// Isolates Held Order SQLCipher WAL queries inside `lib/adapters/database/daos/` (DB-04).
class HeldOrderDao implements HeldOrderRepositoryPort {
  HeldOrderDao(this._db);

  final DatabaseConnectionUser _db;
  final StreamController<String> _changes = StreamController<String>.broadcast();

  Future<void> close() => _changes.close();

  @override
  Future<void> parkHeldOrder({required Order order, required List<OrderLineItem> lineItems}) async {
    final note = order.note?.trim();
    final normalizedOrder = order.copyWith(
      status: OrderStatus.draft,
      note: (note == null || note.isEmpty) ? 'Held Order' : note,
    );
    await _db.transaction(() async {
      await _insertHeldOrder(normalizedOrder, lineItems);
    });
    _notifyChanged(normalizedOrder.shiftId);
  }

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM orders '
          "WHERE shift_id = ? AND status = 'draft' AND note IS NOT NULL "
          'ORDER BY created_at_server_ms ASC',
          variables: <Variable<Object>>[Variable.withString(shiftId)],
        )
        .get();
    return rows.map(_mapOrder).toList(growable: false);
  }

  @override
  Future<int> getHeldOrdersCount(String shiftId) async {
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS cnt FROM orders '
          "WHERE shift_id = ? AND status = 'draft' AND note IS NOT NULL",
          variables: <Variable<Object>>[Variable.withString(shiftId)],
        )
        .getSingle();
    return row.read<int>('cnt');
  }

  @override
  Stream<int> watchHeldOrdersCount(String shiftId) {
    late final StreamController<int> controller;
    StreamSubscription<String>? sub;
    Future<void> emitCount() async {
      if (controller.isClosed) {
        return;
      }
      try {
        final count = await getHeldOrdersCount(shiftId);
        if (!controller.isClosed) {
          controller.add(count);
        }
      } on Object catch (error, stackTrace) {
        if (!controller.isClosed) {
          controller.addError(error, stackTrace);
        }
      }
    }

    controller = StreamController<int>(
      onListen: () {
        unawaited(emitCount());
        sub = _changes.stream.listen((changedShiftId) {
          if (changedShiftId == shiftId) {
            unawaited(emitCount());
          }
        });
      },
      onCancel: () async {
        await sub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async {
    final rows = await _db
        .customSelect(
          'SELECT * FROM order_line_items WHERE order_id = ? ORDER BY rowid ASC',
          variables: <Variable<Object>>[Variable.withString(orderId)],
        )
        .get();
    return rows.map(_mapLineItem).toList(growable: false);
  }

  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async {
    String? affectedShiftId;
    HeldOrderSnapshot? snapshot;
    await _db.transaction(() async {
      if (parkCurrentOrder != null &&
          parkCurrentLineItems != null &&
          parkCurrentLineItems.isNotEmpty) {
        final note = parkCurrentOrder.note?.trim();
        final normalized = parkCurrentOrder.copyWith(
          status: OrderStatus.draft,
          note: (note == null || note.isEmpty) ? 'Auto-parked on resume' : note,
        );
        await _insertHeldOrder(normalized, parkCurrentLineItems);
        affectedShiftId = normalized.shiftId;
      }

      final row = await _db
          .customSelect(
            'SELECT * FROM orders '
            "WHERE id = ? AND status = 'draft' AND note IS NOT NULL LIMIT 1",
            variables: <Variable<Object>>[Variable.withString(heldOrderId)],
          )
          .getSingleOrNull();
      if (row == null) {
        return;
      }
      final order = _mapOrder(row);
      final items = await getLineItemsForOrder(order.id);
      await _db.customUpdate(
        'UPDATE orders SET status = ?, version = version + 1, updated_at_server_ms = ? '
        "WHERE id = ? AND status = 'draft'",
        variables: <Variable<Object>>[
          Variable.withString(OrderStatus.cancelled.wireValue),
          Variable.withInt(nowServerMs),
          Variable.withString(heldOrderId),
        ],
      );
      affectedShiftId = order.shiftId;
      snapshot = HeldOrderSnapshot(order: order, lineItems: items);
    });
    final shiftId = affectedShiftId;
    if (shiftId != null) {
      _notifyChanged(shiftId);
    }
    return snapshot;
  }

  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async {
    final row = await _db
        .customSelect(
          'SELECT shift_id FROM orders WHERE id = ? LIMIT 1',
          variables: <Variable<Object>>[Variable.withString(orderId)],
        )
        .getSingleOrNull();
    if (row == null) {
      return false;
    }
    final shiftId = row.read<String>('shift_id');
    final updated = await _db.customUpdate(
      'UPDATE orders SET status = ?, version = version + 1, updated_at_server_ms = ? '
      "WHERE id = ? AND status = 'draft' AND note IS NOT NULL",
      variables: <Variable<Object>>[
        Variable.withString(OrderStatus.cancelled.wireValue),
        Variable.withInt(nowServerMs),
        Variable.withString(orderId),
      ],
    );
    if (updated > 0) {
      _notifyChanged(shiftId);
      return true;
    }
    return false;
  }

  Future<void> _insertHeldOrder(Order order, List<OrderLineItem> lineItems) async {
    await _db.customInsert(
      'INSERT INTO orders ( '
      'id, receipt_number, shift_id, operator_id, note, subtotal_minor, '
      'discount_mode, discount_minor, net_taxable_minor, tax_minor, '
      'cash_rounding_minor, mdr_minor, total_minor, refundable_remaining_minor, '
      'status, version, created_at_server_ms, updated_at_server_ms '
      ') VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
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
        'quantity, line_total_minor, custom_note '
        ') VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)',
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
  }

  void _notifyChanged(String shiftId) {
    if (!_changes.isClosed) {
      _changes.add(shiftId);
    }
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

  OrderLineItem _mapLineItem(QueryRow row) {
    return OrderLineItem(
      id: row.read<String>('id'),
      orderId: row.read<String>('order_id'),
      catalogItemId: row.readNullable<String>('catalog_item_id'),
      sku: row.read<String>('sku'),
      name: row.read<String>('name'),
      unitPriceMinor: row.read<int>('unit_price_minor'),
      quantity: row.read<int>('quantity'),
      lineTotalMinor: row.read<int>('line_total_minor'),
      customNote: row.readNullable<String>('custom_note'),
    );
  }
}
