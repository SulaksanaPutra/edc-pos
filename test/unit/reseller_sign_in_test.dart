import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/gateway/reseller_bff_adapter.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/value_objects/result.dart';

import 'support/store_money_fixtures.dart';
import 'support/stub_bff.dart';

const Map<String, Object?> _account = <String, Object?>{
  'accessToken': 'token-1',
  'resellerId': 'reseller-01',
  'displayName': 'Test Reseller',
  'shortName': 'Test',
};

const Operator _cashier = Operator(
  id: 'OP-1',
  displayName: 'Test Cashier',
  shortName: 'Cashier',
  role: OperatorRole.staff,
  pinHash: 'sha256:staff_demo',
);

const ResellerSession _session = ResellerSession(
  reseller: Operator(
    id: 'reseller-01',
    displayName: 'Test Reseller',
    shortName: 'Test',
    role: OperatorRole.reseller,
    pinHash: 'reseller:signs-in-online',
    isActive: false,
  ),
  accessToken: 'token-1',
);

void main() {
  late PosDatabase db;
  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    await seedStore(db, operators: const <Operator>[_cashier]);
  });
  tearDown(() => db.close());

  Future<Result<ResellerSession>> signIn(StubBff bff) => ResellerBffAdapter(
    dio: bff.dio,
    database: db,
    storeSettings: WalDao(db),
  ).signIn(resellerCode: ' RS-001 ', pin: '123456');

  test('signing in saves the reseller without adding them to the cashier list', () async {
    final bff = StubBff((_) => (statusCode: 201, body: _account));

    expect(await signIn(bff), const Ok<ResellerSession>(_session));
    expect(bff.requests.single.path, '/v1/resellers/sessions');
    expect(bff.requests.single.data, <String, Object?>{'resellerCode': 'RS-001', 'pin': '123456'});
    expect((await WalDao(db).getActiveOperators()).map((op) => op.id), <String>['OP-1']);
    final saved = await db.select(db.operators).get();
    expect(saved.map((row) => row.id), contains('reseller-01'));
  });

  test('a wrong code or PIN is different from a connection problem', () async {
    final refused = await signIn(StubBff((_) => (statusCode: 401, body: <String, Object?>{})));
    final offline = await signIn(StubBff((_) => null));
    final unreadable = await signIn(
      StubBff((_) => (statusCode: 201, body: <String, Object?>{'accessToken': 'token-1'})),
    );

    String? codeOf(Result<ResellerSession> result) => (result as Err<ResellerSession>).error.code;
    expect(codeOf(refused), NoticeCode.resellerSignInRefused.wireValue);
    expect(codeOf(offline), NoticeCode.resellerSignInUnavailable.wireValue);
    expect(codeOf(unreadable), NoticeCode.resellerSignInUnavailable.wireValue);
  });

  test('a reseller can never replace a store account with the same ID', () async {
    final result = await signIn(
      StubBff((_) => (statusCode: 201, body: <String, Object?>{..._account, 'resellerId': 'OP-1'})),
    );

    expect(result.isErr, isTrue);
    expect((await WalDao(db).getActiveOperators()).single, _cashier);
  });

  test('reseller mode has no shift and no supervisor area, even after an earlier approval', () {
    final coordinator = AppRouteCoordinator()..approvingSupervisorId = 'OP-9';
    expect(coordinator.canOpenSupervisorConsole, isTrue);

    coordinator
      ..startResellerSession(_session, idrTerminalConfig)
      ..approvingSupervisorId = 'OP-9';

    expect(coordinator.accessMode, AccessMode.reseller);
    expect(coordinator.activeShift, isNull);
    expect(coordinator.operatorId, 'reseller-01');
    expect(coordinator.canOpenSupervisorConsole, isFalse);
    expect(coordinator.evaluateAccessRedirect(Routes.supervisor), Routes.register);

    coordinator.clearSession();
    expect(coordinator.resellerSession, isNull);
    expect(coordinator.accessMode, AccessMode.cashierAdmin);
  });
}
