import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/core/utils/session_context.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const testTerminal = TerminalConfig(
    terminalId: 'POS-TEST-01',
    storeName: 'Test Store',
    branchCode: 'TEST-01',
    registerLabel: 'Register 01',
    defaultFloatMinor: 1500000,
    inventoryTrackingEnabled: true,
  );
  const testOperator = Operator(
    id: 'op-cashier-01',
    displayName: 'Test Cashier',
    shortName: 'Cashier',
    role: OperatorRole.cashier,
    pinHash: 'sha256:test',
  );

  group('SessionContext', () {
    test('hydrates TerminalConfig, ShiftSession, and Operator from Drift', () async {
      final db = AegisDatabase(NativeDatabase.memory());
      final wal = WalRepositoryImpl(db);
      addTearDown(db.close);

      await wal.dao.insertTerminalConfigIfAbsent(testTerminal);
      await wal.dao.insertOperatorIfAbsent(testOperator);
      const shift = ShiftSession(
        id: 'shift-01',
        terminalId: 'POS-TEST-01',
        batchNumber: 402,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-cashier-01',
        activeOperatorId: 'op-cashier-01',
        openingFloatMinor: 1500000,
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
      final db = AegisDatabase(NativeDatabase.memory());
      final wal = WalRepositoryImpl(db);
      addTearDown(db.close);

      await wal.dao.insertTerminalConfigIfAbsent(testTerminal);
      await wal.dao.insertOperatorIfAbsent(testOperator);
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
