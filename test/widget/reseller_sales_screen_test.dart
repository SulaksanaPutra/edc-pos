import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/hosts/reseller_sales_route_host.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/tenants/default/default_module.dart';

import '../unit/support/store_money_fixtures.dart';
import '../unit/support/stub_bff.dart';

const ResellerSession _session = ResellerSession(
  reseller: Operator(
    id: 'reseller-01',
    displayName: 'Test Reseller',
    shortName: 'Reseller',
    role: OperatorRole.reseller,
    pinHash: 'none',
    isActive: false,
  ),
  accessToken: 'token-1',
);

Map<String, Object?> _sale(
  String name,
  String status, {
  int refunded = 0,
  int reversed = 0,
  int paid = 150000,
  int commission = 15000,
  int pending = 0,
}) => <String, Object?>{
  'bookingCode': 'BK-$status',
  'guestName': name,
  'scheduledTimeLabel': '21 May 2030, 09:00',
  'soldAtMs': 1900000000000,
  'amountMinor': 150000,
  'paidAmountMinor': paid,
  'refundedMinor': refunded,
  'commissionMinor': commission,
  'commissionPendingMinor': pending,
  'commissionReversedMinor': reversed,
  'status': status,
};

StubReply _sales([List<Map<String, Object?>> sales = const <Map<String, Object?>>[]]) => (
  statusCode: 200,
  body: <String, Object?>{'todaySalesMinor': 987000, 'todayCommissionMinor': 4321, 'sales': sales},
);

Finder _key(String value) => find.byKey(ValueKey<String>(value));

Finder _textIn(String key, String text) =>
    find.descendant(of: _key(key), matching: find.textContaining(text, findRichText: true));

Future<StubBff> _pumpSales(
  WidgetTester tester,
  StubReply? Function() reply, {
  AppLanguage language = AppLanguage.english,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final db = PosDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await seedStore(db);
  final bff = StubBff((_) => reply());
  final sl = GetIt.asNewInstance();
  await registerStagingDependencies(
    tenant: DefaultModule.instance,
    locator: sl,
    databaseOverride: db,
    bffDioOverride: bff.dio,
    deferInitialSync: true,
  );
  await tester.pumpWidget(
    MaterialApp.router(
      theme: PosTheme.light.copyWith(
        extensions: <ThemeExtension<dynamic>>[PosStrings.forLanguage(language)],
      ),
      builder: (_, child) => StoreMoneyScope(settings: idrStoreMoney, child: child!),
      routerConfig: GoRouter(
        routes: <RouteBase>[
          GoRoute(
            path: '/',
            builder: (_, _) => ResellerSalesRouteHost(locator: sl, session: _session),
          ),
        ],
      ),
    ),
  );
  return bff;
}

void main() {
  testWidgets('sales and commission are shown as the backend sent them', (tester) async {
    final bff = await _pumpSales(
      tester,
      () => _sales(<Map<String, Object?>>[
        _sale('Paid Customer', 'paid'),
        _sale('Partly Customer', 'partially_refunded', refunded: 50000, reversed: 5000),
        _sale('Refunded Customer', 'refunded', refunded: 150000, reversed: 15000),
      ]),
    );
    expect(_key('reseller-sales-loading'), findsOneWidget);
    await tester.pumpAndSettle();

    final request = bff.requests.singleWhere((request) => request.path.endsWith('/sales'));
    expect(request.path, '/v1/resellers/reseller-01/sales');
    expect(request.headers['Authorization'], 'Bearer token-1');
    expect(_textIn('reseller-today-sales', '987.000'), findsOneWidget);
    expect(_textIn('reseller-today-commission', '4.321'), findsOneWidget);
    expect(find.text('Paid Customer'), findsOneWidget);
    expect(find.text('21 May 2030, 09:00'), findsWidgets);
    expect(find.text('Partly refunded'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Refunded'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Commission taken back'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('commission that waits for check-in is shown apart from earned commission', (
    tester,
  ) async {
    await _pumpSales(
      tester,
      () => _sales(<Map<String, Object?>>[
        _sale('Half Customer', 'partly_paid', paid: 75000, commission: 7501, pending: 7499),
        _sale('Later Customer', 'unpaid', paid: 0, commission: 0, pending: 15000),
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.text('Partly paid'), findsOneWidget);
    expect(_textIn('reseller-paid-so-far', '75.000'), findsOneWidget);
    expect(_textIn('reseller-commission-pending', '7.499'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Not paid yet'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(_textIn('reseller-commission-pending', '15.000'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a reseller without sales sees an empty list', (tester) async {
    await _pumpSales(tester, _sales);
    await tester.pumpAndSettle();
    expect(find.text('No sales yet'), findsOneWidget);
  });

  testWidgets('being offline is explained, and older sales stay visible', (tester) async {
    StubReply? reply;
    await _pumpSales(tester, () => reply);
    await tester.pumpAndSettle();
    expect(find.text('Cannot show your sales'), findsOneWidget);

    reply = _sales(<Map<String, Object?>>[_sale('Paid Customer', 'paid')]);
    await tester.tap(_key('reseller-sales-retry-btn'));
    await tester.pumpAndSettle();
    expect(find.text('Paid Customer'), findsOneWidget);

    reply = null;
    await tester.tap(_key('reseller-sales-refresh-btn'));
    await tester.pumpAndSettle();
    expect(_key('reseller-sales-not-updated'), findsOneWidget);
    expect(find.text('Paid Customer'), findsOneWidget);
  });

  testWidgets('an ended sign-in and unreadable amounts are not shown as sales', (tester) async {
    var reply = (statusCode: 401, body: <String, Object?>{});
    await _pumpSales(tester, () => reply);
    await tester.pumpAndSettle();
    expect(find.textContaining('Your sign-in has ended'), findsOneWidget);

    reply = (
      statusCode: 200,
      body: <String, Object?>{
        'todaySalesMinor': -1,
        'todayCommissionMinor': 0,
        'sales': <Object?>[],
      },
    );
    await tester.tap(_key('reseller-sales-retry-btn'));
    await tester.pumpAndSettle();
    expect(_key('reseller-sales-unavailable'), findsOneWidget);
  });

  testWidgets('the screen is shown in Indonesian', (tester) async {
    await _pumpSales(tester, _sales, language: AppLanguage.indonesian);
    await tester.pumpAndSettle();
    expect(find.text('Penjualan Saya'), findsNothing);
    expect(find.text('Komisi hari ini'), findsOneWidget);
    expect(find.text('Belum ada penjualan'), findsOneWidget);
  });
}
