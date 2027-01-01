import 'package:drift/drift.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';

class ResellerBookingDao {
  ResellerBookingDao(this._db);

  final PosDatabase _db;

  Future<List<String>> getPaidOrderIdsWithoutBooking() async {
    final query =
        _db.selectOnly(_db.orders, distinct: true).join(<Join<HasResultSet, dynamic>>[
            innerJoin(
              _db.paymentLegs,
              _db.paymentLegs.orderId.equalsExp(_db.orders.id),
              useColumns: false,
            ),
          ])
          ..addColumns(<Expression<Object>>[_db.orders.id])
          ..where(
            _db.orders.resellerBookingJson.isNotNull() &
                _db.orders.resellerBookingCode.isNull() &
                _db.paymentLegs.fsmState.isInValues(const <PaymentLegState>[
                  PaymentLegState.paid,
                  PaymentLegState.settled,
                ]),
          )
          ..orderBy(<OrderingTerm>[OrderingTerm.asc(_db.orders.id)]);
    return <String>[for (final row in await query.get()) row.read(_db.orders.id)!];
  }

  Future<void> saveBookingCode(String orderId, String bookingCode) =>
      (_db.update(_db.orders)..where((t) => t.id.equals(orderId))).write(
        OrdersCompanion(resellerBookingCode: Value<String?>(bookingCode)),
      );
}
