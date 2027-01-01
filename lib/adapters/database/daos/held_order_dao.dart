import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/currency_dao.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/held_order_repository_port.dart';

export 'package:pos/ports/held_order_repository_port.dart';

class HeldOrderDao implements HeldOrderRepositoryPort {
  HeldOrderDao(this._db);

  final PosDatabase _db;
  late final CurrencyDao _currencies = CurrencyDao(_db);
  final StreamController<String> _changes = StreamController<String>.broadcast();

  @override
  Future<void> dispose() => _changes.close();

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
  Future<int> getHeldOrdersCount(String shiftId) async {
    final countExp = _db.orders.id.count();
    return (_db.selectOnly(_db.orders)
          ..addColumns(<Expression<Object>>[countExp])
          ..where(
            _db.orders.shiftId.equals(shiftId) &
                _db.orders.status.equalsValue(OrderStatus.draft) &
                _db.orders.note.isNotNull(),
          ))
        .map((row) => row.read(countExp) ?? 0)
        .getSingle();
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
    final rows =
        await (_db.select(_db.orderLineItems)
              ..where((t) => t.orderId.equals(orderId))
              ..orderBy(<OrderClauseGenerator<$OrderLineItemsTable>>[
                (t) => OrderingTerm.asc(t.rowId),
              ]))
            .get();
    return _currencies.mapRows(rows, (row) => row.currencyCode, _mapLineItem);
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
      final row =
          await (_db.select(_db.orders)
                ..where(
                  (t) =>
                      t.id.equals(heldOrderId) &
                      t.status.equalsValue(OrderStatus.draft) &
                      t.note.isNotNull(),
                )
                ..limit(1))
              .getSingleOrNull();
      if (row == null) {
        return;
      }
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
      final order = _mapOrder(row, await _currencies.byCode(row.currencyCode));
      final items = await getLineItemsForOrder(order.id);
      await (_db.update(
        _db.orders,
      )..where((t) => t.id.equals(heldOrderId) & t.status.equalsValue(OrderStatus.draft))).write(
        OrdersCompanion(
          status: const Value<OrderStatus>(OrderStatus.cancelled),
          version: Value<int>(row.version + 1),
          updatedAtServerMs: Value<int>(nowServerMs),
        ),
      );
      affectedShiftId = order.shiftId;
      snapshot = HeldOrderSnapshot(order: order, lineItems: items);
    });
    _notifyChanged(affectedShiftId);
    return snapshot;
  }

  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async {
    final row =
        await (_db.select(_db.orders)
              ..where((t) => t.id.equals(orderId))
              ..limit(1))
            .getSingleOrNull();
    if (row == null) {
      return false;
    }
    final updated =
        await (_db.update(_db.orders)..where(
              (t) =>
                  t.id.equals(orderId) &
                  t.status.equalsValue(OrderStatus.draft) &
                  t.note.isNotNull(),
            ))
            .write(
              OrdersCompanion(
                status: const Value<OrderStatus>(OrderStatus.cancelled),
                version: Value<int>(row.version + 1),
                updatedAtServerMs: Value<int>(nowServerMs),
              ),
            );
    if (updated > 0) {
      _notifyChanged(row.shiftId);
      return true;
    }
    return false;
  }

  Future<void> _insertHeldOrder(Order order, List<OrderLineItem> lineItems) async {
    await _db
        .into(_db.orders)
        .insert(
          OrdersCompanion.insert(
            id: order.id,
            receiptNumber: order.receiptNumber,
            shiftId: Value<String?>(order.shiftId),
            resellerId: Value<String?>(order.resellerId),
            operatorId: order.operatorId,
            note: Value<String?>(order.note),
            heldCouponJson: Value<String?>(_encode(order.heldCoupon?.toJson())),
            heldBookingJson: Value<String?>(_encode(order.heldBooking?.toJson())),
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
  }

  void _notifyChanged(String? shiftId) {
    if (shiftId != null && !_changes.isClosed) {
      _changes.add(shiftId);
    }
  }

  static String? _encode(Map<String, Object?>? json) => json == null ? null : jsonEncode(json);

  static Map<String, Object?>? _decode(String? raw) =>
      raw == null ? null : jsonDecode(raw) as Map<String, Object?>;

  Order _mapOrder(OrderRow row, Currency currency) {
    final coupon = _decode(row.heldCouponJson);
    final booking = _decode(row.heldBookingJson);
    return Order(
      id: row.id,
      receiptNumber: row.receiptNumber,
      shiftId: row.shiftId,
      resellerId: row.resellerId,
      operatorId: row.operatorId,
      note: row.note,
      heldCoupon: coupon == null ? null : AppliedCoupon.fromJson(coupon, currency),
      heldBooking: booking == null ? null : Booking.fromJson(booking, currency),
      subtotalMinor: Money(row.subtotalMinor, currency),
      discountMode: row.discountMode,
      discountMinor: Money(row.discountMinor, currency),
      netTaxableMinor: Money(row.netTaxableMinor, currency),
      tax: TaxRule(label: row.taxLabel, basisPoints: row.taxBasisPoints),
      taxMinor: Money(row.taxMinor, currency),
      cashRoundingMinor: Money(row.cashRoundingMinor, currency),
      mdrMinor: Money(row.mdrMinor, currency),
      totalMinor: Money(row.totalMinor, currency),
      refundableRemainingMinor: Money(row.refundableRemainingMinor, currency),
      status: row.status,
      version: row.version,
      createdAtServerMs: row.createdAtServerMs,
      updatedAtServerMs: row.updatedAtServerMs,
    );
  }

  OrderLineItem _mapLineItem(OrderLineItemRow row, Currency currency) {
    return OrderLineItem(
      id: row.id,
      orderId: row.orderId,
      catalogItemId: row.catalogItemId,
      sku: row.sku,
      name: row.name,
      unitPriceMinor: Money(row.unitPriceMinor, currency),
      quantity: row.quantity,
      lineTotalMinor: Money(row.lineTotalMinor, currency),
      customNote: row.customNote,
    );
  }
}
