import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/currency_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/domain/entities/order.dart' as domain;
import 'package:pos/domain/entities/refund_record.dart' as domain;
import 'package:pos/domain/entities/shift_session.dart' as domain;
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/order_reversal_port.dart';

class OrderReversalDao implements OrderReversalPort {
  OrderReversalDao(this._db);

  static const int _maxMatches = 20;

  final PosDatabase _db;
  late final CurrencyDao _currencies = CurrencyDao(_db);
  late final WalDao _wal = WalDao(_db);

  @override
  Future<domain.ShiftSession?> getShiftOfOrder(String orderId) async {
    final row =
        await (_db.select(_db.shiftSessions).join(<Join<HasResultSet, dynamic>>[
              innerJoin(
                _db.orders,
                _db.orders.shiftId.equalsExp(_db.shiftSessions.id),
                useColumns: false,
              ),
            ])..where(_db.orders.id.equals(orderId)))
            .map((row) => row.readTable(_db.shiftSessions))
            .getSingleOrNull();
    return row == null
        ? null
        : WalDao.shiftFromRow(row, await _currencies.byCode(row.currencyCode));
  }

  @override
  Future<List<domain.RefundRecord>> getRefundsForOrder(String orderId) async {
    final rows =
        await (_db.select(_db.refundRecords)
              ..where((t) => t.orderId.equals(orderId))
              ..orderBy(<OrderClauseGenerator<$RefundRecordsTable>>[
                (t) => OrderingTerm.asc(t.rowId),
              ]))
            .get();
    return _currencies.mapRows(rows, (row) => row.currencyCode, WalDao.refundFromRow);
  }

  @override
  Future<List<domain.Order>> findSettledOrders(String query) async {
    final text = query.trim();
    if (text.isEmpty) {
      return const <domain.Order>[];
    }
    final ids =
        await (_db.selectOnly(_db.orders, distinct: true).join(<Join<HasResultSet, dynamic>>[
                innerJoin(
                  _db.shiftSessions,
                  _db.shiftSessions.id.equalsExp(_db.orders.shiftId),
                  useColumns: false,
                ),
                leftOuterJoin(
                  _db.paymentLegs,
                  _db.paymentLegs.orderId.equalsExp(_db.orders.id),
                  useColumns: false,
                ),
              ])
              ..addColumns(<Expression<Object>>[_db.orders.id, _db.orders.createdAtServerMs])
              ..where(
                _db.shiftSessions.batchStatus.equalsValue(BatchStatus.settled) &
                    _db.orders.status.isInValues(const <OrderStatus>[
                      OrderStatus.paid,
                      OrderStatus.partiallyRefunded,
                      OrderStatus.voided,
                    ]) &
                    (_db.orders.id.contains(text) |
                        _db.orders.receiptNumber.contains(text) |
                        _db.paymentLegs.edcReference.contains(text) |
                        _db.paymentLegs.approvalCode.contains(text) |
                        _db.paymentLegs.gatewayIntentId.contains(text) |
                        _db.paymentLegs.maskedPan.contains(text)),
              )
              ..orderBy(<OrderingTerm>[OrderingTerm.desc(_db.orders.createdAtServerMs)])
              ..limit(_maxMatches))
            .map((row) => row.read(_db.orders.id)!)
            .get();
    return <domain.Order>[for (final id in ids) ?await _wal.getOrderById(id)];
  }

  @override
  Future<int> countCardRefundsSince({
    required String cardTokenHash,
    required int sinceServerMs,
  }) async {
    final count = _db.refundRecords.id.count();
    return (_db.selectOnly(_db.refundRecords).join(<Join<HasResultSet, dynamic>>[
            innerJoin(
              _db.paymentLegs,
              _db.paymentLegs.id.equalsExp(_db.refundRecords.paymentLegId),
              useColumns: false,
            ),
          ])
          ..addColumns(<Expression<Object>>[count])
          ..where(
            _db.paymentLegs.cardTokenHash.equals(cardTokenHash) &
                _db.refundRecords.createdAtServerMs.isBiggerOrEqualValue(sinceServerMs),
          ))
        .map((row) => row.read(count) ?? 0)
        .getSingle();
  }

  @override
  Future<Map<TenderType, Money>> getRefundTotalsSince(int sinceServerMs) async {
    final rows =
        await (_db.select(_db.refundRecords).join(<Join<HasResultSet, dynamic>>[
              innerJoin(
                _db.paymentLegs,
                _db.paymentLegs.id.equalsExp(_db.refundRecords.paymentLegId),
              ),
              innerJoin(
                _db.orders,
                _db.orders.id.equalsExp(_db.refundRecords.orderId),
                useColumns: false,
              ),
            ])..where(
              _db.refundRecords.createdAtServerMs.isBiggerOrEqualValue(sinceServerMs) &
                  _db.orders.shiftId.isNotNull() &
                  _db.paymentLegs.fsmState.equalsValue(PaymentLegState.reversed).not(),
            ))
            .get();
    final totals = <TenderType, Money>{};
    for (final row in rows) {
      final refund = row.readTable(_db.refundRecords);
      final tender = row.readTable(_db.paymentLegs).tenderType;
      final amount = Money(refund.amountMinor, await _currencies.byCode(refund.currencyCode));
      totals[tender] = (totals[tender] ?? Money.zero(amount.currency)) + amount;
    }
    return totals;
  }
}
