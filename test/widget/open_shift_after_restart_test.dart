import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/default/default_module.dart';

import '../unit/support/store_money_fixtures.dart';

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  Future<GetIt> launch(WidgetTester tester, {required String openShiftId}) async {
    tester.view
      ..physicalSize = const Size(1180, 820)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedStore(
      db,
      operators: <Operator>[
        Operator(
          id: 'op-owner',
          displayName: 'Shift Owner',
          shortName: 'Owner',
          role: OperatorRole.staff,
          pinHash: Sha256Hasher.digestHex('op-owner:123456'),
        ),
      ],
    );
    await WalDao(db).saveShiftSession(
      ShiftSession(
        id: openShiftId,
        terminalId: idrTerminalConfig.terminalId,
        batchNumber: 1,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-owner',
        activeOperatorId: 'op-owner',
        openingFloatMinor: const Money(0, idr),
        status: ShiftStatus.open,
        openedAtServerMs: 1735000000000,
        openedAtMonotonicMs: 1,
      ),
    );
    final sl = GetIt.asNewInstance();
    await registerStagingDependencies(
      tenant: DefaultModule.instance,
      locator: sl,
      databaseOverride: db,
    );
    await tester.pumpWidget(
      PosApp(
        router: createPosRouter(
          navGuard: sl<PaymentNavGuard>(),
          environmentLabel: 'STAGING',
          chaosEnabled: true,
          initialLocation: Routes.register,
          initialAccessMode: AccessMode.selfCheckout,
          locator: sl,
        ),
        environmentLabel: 'STAGING',
        chaosEnabled: true,
        sessionContext: sl<SessionContext>(),
        masterDataSync: sl<MasterDataSyncPort>(),
      ),
    );
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    return sl;
  }

  testWidgets('a cashier shift left open is never handed to a self-checkout guest', (tester) async {
    final sl = await launch(tester, openShiftId: 'shift-staff');

    expect(find.byType(OpenShiftScreen), findsOneWidget);
    expect(find.text('Terminal Locked'), findsOneWidget);
    expect(sl<SessionContext>().activeOperator, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a self-checkout shift left open continues in self-checkout', (tester) async {
    final sl = await launch(tester, openShiftId: 'guest-shift-1');

    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(sl<SessionContext>().activeShift?.id, 'guest-shift-1');
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}
