import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/kala_roastery_seed.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/core/utils/session_context.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SessionContext', () {
    test('hydrates TerminalConfig, ShiftSession, and Operator from Drift', () async {
      final db = AegisDatabase(NativeDatabase.memory());
      final wal = WalRepositoryImpl(db);
      addTearDown(db.close);

      await KalaRoasterySeed.seedIfAbsent(wal.dao);
      final shift = ShiftSession(
        id: 'shift-01',
        terminalId: KalaRoasterySeed.terminalConfig.terminalId,
        batchNumber: 402,
        batchStatus: BatchStatus.open,
        ownerOperatorId: KalaRoasterySeed.operators.first.id,
        activeOperatorId: KalaRoasterySeed.operators.first.id,
        openingFloatMinor: KalaRoasterySeed.terminalConfig.defaultFloatMinor,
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
      expect(snapshot.storeName, KalaRoasterySeed.terminalConfig.storeName);
      expect(snapshot.branchCode, KalaRoasterySeed.terminalConfig.branchCode);
      expect(snapshot.registerLabel, KalaRoasterySeed.terminalConfig.registerLabel);
      expect(snapshot.terminalId, KalaRoasterySeed.terminalConfig.terminalId);
      expect(snapshot.activeShift, shift);
      expect(snapshot.activeOperator?.id, KalaRoasterySeed.operators.first.id);
      expect(notifyCount, 1);
    });

    test('zeroizes terminal, shift, and operator custody reactively', () async {
      final db = AegisDatabase(NativeDatabase.memory());
      final wal = WalRepositoryImpl(db);
      addTearDown(db.close);

      await KalaRoasterySeed.seedIfAbsent(wal.dao);
      final session = SessionContext(walRepository: wal);
      await session.hydrate();
      session.setActiveOperator(KalaRoasterySeed.operators.first);
      expect(session.activeOperator, isNotNull);

      session.zeroize();
      expect(session.isZeroized, isTrue);
      expect(session.terminalConfig, isNull);
      expect(session.activeShift, isNull);
      expect(session.activeOperator, isNull);
    });
  });
}
