import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/security/simulated_attestation_adapter.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';

import 'support/store_money_fixtures.dart';

void main() {
  test('each launch opens a new shift with the next batch number', () async {
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedStore(
      db,
      operators: <Operator>[
        Operator(
          id: 'op-1',
          displayName: 'Cashier',
          shortName: 'Cashier',
          role: OperatorRole.staff,
          pinHash: Sha256Hasher.digestHex('op-1:123456'),
        ),
      ],
    );
    final wal = WalDao(db);

    Future<ShiftSession> launchAndOpenShift(int serverMs) async {
      final bloc = OpenShiftBloc(
        walRepository: wal,
        attestationPort: SimulatedAttestationAdapter(),
        dualClock: FakeDualClock(initialServerSyncedMs: serverMs, initialMonotonicMs: 5000),
        initialIdentity: const OpenShiftTerminalIdentity(
          storeName: '',
          branchCode: '',
          terminalId: '',
        ),
      );
      addTearDown(bloc.close);
      bloc.add(const OpenShiftInitialized());
      await bloc.stream.firstWhere((state) => !state.isLoading && state.operators.isNotEmpty);
      for (final digit in '123456'.split('')) {
        bloc.add(OpenShiftPinDigitPressed(digit));
      }
      bloc.add(const OpenShiftSubmitted());
      return (await bloc.stream
          .map((state) => state.committedShift)
          .firstWhere((shift) => shift != null))!;
    }

    final first = await launchAndOpenShift(1735000000000);
    await wal.saveShiftSession(
      first.copyWith(status: ShiftStatus.closed, batchStatus: BatchStatus.settled),
    );
    final second = await launchAndOpenShift(1735086400000);

    expect(second.id, isNot(first.id));
    expect((first.batchNumber, second.batchNumber), (1, 2));
    expect(await db.select(db.shiftSessions).get(), hasLength(2));
  });
}
