import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

void main() {
  const testTerminal = TerminalConfig(
    moneySettings: idrStoreMoney,
    terminalId: 'POS-TEST-01',
    storeName: 'Test Store',
    branchCode: 'TEST-01',
    registerLabel: 'Register 01',
    defaultFloatMinor: Money(1500000, idr),
    inventoryTrackingEnabled: true,
  );
  const testOperator = Operator(
    id: 'op-cashier-01',
    displayName: 'Test Cashier',
    shortName: 'Cashier',
    role: OperatorRole.staff,
    pinHash: 'sha256:test',
  );

  group('SessionContext', () {
    test('hydrates TerminalConfig, ShiftSession, and Operator from Drift', () async {
      final db = PosDatabase(NativeDatabase.memory());
      final wal = WalDao(db);
      addTearDown(db.close);

      await wal.insertTerminalConfigIfAbsent(testTerminal);
      await wal.insertOperatorIfAbsent(testOperator);
      const shift = ShiftSession(
        id: 'shift-01',
        terminalId: 'POS-TEST-01',
        batchNumber: 402,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-cashier-01',
        activeOperatorId: 'op-cashier-01',
        openingFloatMinor: Money(1500000, idr),
        status: ShiftStatus.open,
        openedAtServerMs: 1735000000000,
        openedAtMonotonicMs: 0,
      );
      await wal.saveShiftSession(shift);

      final session = SessionContext(walRepository: wal);
      var notifyCount = 0;
      session.addListener(() => notifyCount += 1);

      final snapshot = await session.hydrate();
      expect(snapshot.isHydrated, isTrue);
      expect(snapshot.isZeroized, isFalse);
      expect(snapshot.storeName, testTerminal.storeName);
      expect(snapshot.branchCode, testTerminal.branchCode);
      expect(snapshot.registerLabel, testTerminal.registerLabel);
      expect(snapshot.terminalId, testTerminal.terminalId);
      expect(snapshot.activeShift, shift);
      expect(snapshot.activeOperator?.id, testOperator.id);
      expect(notifyCount, 1);
    });

    test('zeroizes terminal, shift, and operator custody reactively', () async {
      final db = PosDatabase(NativeDatabase.memory());
      final wal = WalDao(db);
      addTearDown(db.close);

      await wal.insertTerminalConfigIfAbsent(testTerminal);
      await wal.insertOperatorIfAbsent(testOperator);
      final session = SessionContext(walRepository: wal);
      await session.hydrate();
      session.setActiveOperator(testOperator);
      expect(session.activeOperator, isNotNull);

      session.zeroize();
      expect(session.isZeroized, isTrue);
      expect(session.terminalConfig, isNull);
      expect(session.activeShift, isNull);
      expect(session.activeOperator, isNull);
    });
  });
}
