import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/database_tables.dart';

void main() {
  group('PosDatabase 13-table v1 schema & FK enforcement (DB-01..DB-04)', () {
    test('creates all 13 canonical domain tables on v1 initialization', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final tables = await db.pragmaDao.listUserTables();
      final expectedSorted = List<String>.of(kSchemaTableNames)..sort();

      expect(tables.length, equals(13));
      expect(tables, equals(expectedSorted));
    });

    test('enforces foreign key constraints on orders and payment_legs', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final orderFks = await db.pragmaDao.listForeignKeys('orders');
      expect(orderFks.length, equals(2));

      final legFks = await db.pragmaDao.listForeignKeys('payment_legs');
      expect(legFks.length, equals(1));

      await expectLater(
        () => db.pragmaDao.executeStatement('''
          INSERT INTO orders (
            id, receipt_number, shift_id, operator_id,
            subtotal_minor, discount_mode, discount_minor,
            net_taxable_minor, tax_minor, cash_rounding_minor,
            mdr_minor, total_minor, refundable_remaining_minor,
            status, version, created_at_server_ms, updated_at_server_ms
          ) VALUES (
            '01950000-0000-7000-8000-000000000100', 'RCP-1',
            'missing-shift', 'missing-op',
            10000, 'NONE', 0, 10000, 0, 0, 0, 10000, 10000,
            'DRAFT', 1, 1735000000000, 1735000000000
          )
          '''),
        throwsA(isA<Exception>()),
      );
    });
  });
}
