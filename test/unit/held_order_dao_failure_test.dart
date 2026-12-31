import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';

void main() {
  late PosDatabase db;
  late HeldOrderDao dao;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    dao = HeldOrderDao(db);
    expect(await dao.getHeldOrdersCount('SHIFT-1'), 0);
    await db.customStatement('PRAGMA foreign_keys = OFF');
    await db.customStatement('DROP TABLE orders');
  });

  tearDown(() async {
    await dao.dispose();
    await db.close();
  });

  test('reports storage failures instead of an empty held-order result', () async {
    await expectLater(dao.getHeldOrdersCount('SHIFT-1'), throwsA(isA<Object>()));
    await expectLater(dao.getHeldOrders('SHIFT-1'), throwsA(isA<Object>()));
    await expectLater(
      dao.discardHeldOrder(orderId: 'ORDER-1', nowServerMs: 1),
      throwsA(isA<Object>()),
    );
  });

  test('forwards storage failures to held-order count listeners', () async {
    await expectLater(dao.watchHeldOrdersCount('SHIFT-1'), emitsError(isA<Object>()));
  });
}
