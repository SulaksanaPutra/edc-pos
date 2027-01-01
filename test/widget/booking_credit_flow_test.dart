import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/presentation/widgets/choose_payment_method_modal.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/senja/senja_module.dart';
import 'package:pos/tenants/senja/senja_profile.dart';

import '../unit/support/store_money_fixtures.dart';
import '../unit/support/stub_bff.dart';

const Operator _cashier = Operator(
  id: 'op-1',
  displayName: 'Test Cashier',
  shortName: 'Cashier',
  role: OperatorRole.staff,
  pinHash: 'none',
);

const ShiftSession _shift = ShiftSession(
  id: 'shift-1',
  terminalId: 'TERM-TEST-01',
  batchNumber: 1,
  batchStatus: BatchStatus.open,
  ownerOperatorId: 'op-1',
  activeOperatorId: 'op-1',
  openingFloatMinor: zeroIdr,
  status: ShiftStatus.open,
  openedAtServerMs: 1,
  openedAtMonotonicMs: 1,
);

const CatalogItem _dish = CatalogItem(
  id: 'dish-1',
  sku: 'DISH-1',
  name: 'Fish Plate',
  categoryId: 'food',
  categoryName: 'Food',
  unitPriceMinor: Money(100000, idr),
);

Finder _key(String value) => find.byKey(ValueKey<String>(value));

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _settle(tester);
}

void main() {
  late PosDatabase db;
  late GoRouter router;
  late StubBff bff;
  late bool isClaimed;
  late int creditMinor;

  StubReply? reply(RequestOptions request) {
    if (request.path.endsWith('/check-in') && isClaimed) {
      return (statusCode: 409, body: <String, Object?>{});
    }
    if (request.path.endsWith('/sessions')) {
      return (
        statusCode: 201,
        body: <String, Object?>{
          'sessionId': 'CHK-1',
          'terminalId': 'TERM-TEST-01',
          'qrPayload': 'QR',
          'issuedAtServerMs': 1,
          'expiresAtServerMs': 60001,
        },
      );
    }
    if (request.path.contains('/v1/bookings/BK-SEAT')) {
      return (
        statusCode: 200,
        body: <String, Object?>{
          'bookingCode': 'BK-SEAT',
          'guestName': 'Test Guest',
          'totalAmountMinor': creditMinor,
          'paidAmountMinor': creditMinor,
          'remainingBalanceMinor': 0,
          'creditMinor': creditMinor,
          'status': 'paid',
        },
      );
    }
    return null;
  }

  Future<void> openRegister(WidgetTester tester) async {
    isClaimed = false;
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PosTokenResolver.activate(SenjaProfile.profile.tokens);
    addTearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));
    db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await seedStore(
      db,
      operators: const <Operator>[_cashier],
      catalogItems: const <CatalogItem>[_dish],
    );
    await WalDao(db).saveShiftSession(_shift);
    bff = StubBff(reply);
    final sl = GetIt.asNewInstance();
    await registerStagingDependencies(
      tenant: SenjaModule.instance,
      locator: sl,
      databaseOverride: db,
      bffDioOverride: bff.dio,
      hardwareSimDioOverride: bff.dio,
      deferInitialSync: true,
    );
    sl<SessionContext>()
      ..setTerminalConfig(idrTerminalConfig)
      ..setActiveOperator(_cashier)
      ..setActiveShift(_shift);
    router = createPosRouter(
      navGuard: sl<PaymentNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: false,
      initialLocation: Routes.register,
      locator: sl,
    );
    await tester.pumpWidget(
      PosApp(
        router: router,
        environmentLabel: 'STAGING',
        chaosEnabled: false,
        sessionContext: sl<SessionContext>(),
        masterDataSync: sl<MasterDataSyncPort>(),
        copy: SenjaProfile.profile.copy,
      ),
    );
    await _settle(tester);
  }

  Future<void> addCredit(WidgetTester tester) async {
    await _tap(tester, _key('pos-booking-lookup-btn'));
    await tester.enterText(
      find.descendant(of: _key('booking-code-input'), matching: find.byType(TextField)),
      'BK-SEAT',
    );
    await _tap(tester, _key('booking-find-btn'));
    expect(find.text('Booking Credit'), findsOneWidget);
    await _tap(tester, find.text('Add Credit to Bill'));
  }

  List<String> claims() => <String>[
    for (final request in bff.requests)
      if (request.path.endsWith('/check-in')) request.path,
  ];

  testWidgets('a seat credit pays the whole bill and opens the receipt', (tester) async {
    creditMinor = 2000000;
    await openRegister(tester);
    await addCredit(tester);
    expect(find.text('Credit left: Rp 2.000.000'), findsOneWidget);
    expect(find.byType(ChoosePaymentMethodModal), findsNothing);

    await _tap(tester, find.text('Fish Plate').first);
    expect(find.text('Credit left: Rp 1.889.000'), findsOneWidget);
    expect(claims(), isEmpty);
    await _tap(tester, find.text('Close Bill'));

    expect(find.byType(ReceiptConfirmedScreen), findsOneWidget);
    expect(claims(), hasLength(1));
    expect(await WalDao(db).getCompletedOrders('shift-1'), hasLength(1));
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a used booking keeps the bill open and says why', (tester) async {
    creditMinor = 2000000;
    await openRegister(tester);
    await addCredit(tester);
    await _tap(tester, find.text('Fish Plate').first);
    isClaimed = true;
    await tester.tap(find.text('Close Bill'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(ReceiptConfirmedScreen), findsNothing);
    expect(find.text('This booking has already been checked in.'), findsOneWidget);
    expect(await WalDao(db).getCompletedOrders('shift-1'), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('a bill above the credit still asks for a payment', (tester) async {
    creditMinor = 50000;
    await openRegister(tester);
    await addCredit(tester);
    await _tap(tester, find.text('Fish Plate').first);
    expect(find.text('Credit left: Rp 0'), findsOneWidget);
    expect(find.text('Close Bill'), findsNothing);
    await _tap(tester, _key('cart-charge-btn'));
    expect(find.byType(ChoosePaymentMethodModal), findsOneWidget);
    expect(claims(), isEmpty);
    await tester.pump(const Duration(seconds: 3));
  });
}
