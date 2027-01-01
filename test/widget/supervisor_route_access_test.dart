import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/reseller/presentation/screens/reseller_sales_screen.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/default/default_module.dart';

import '../unit/support/store_money_fixtures.dart';

Operator _operator(OperatorRole role) => Operator(
  id: 'OP-${role.wireValue}',
  displayName: 'Test ${role.wireValue}',
  shortName: 'Test',
  role: role,
  pinHash: 'sha256:${role.wireValue}_demo',
);

Set<String> _registeredPaths(GoRouter router) {
  final paths = <String>{};
  void collect(List<RouteBase> routes, String parent) {
    for (final route in routes) {
      final path = route is GoRoute
          ? (route.path.startsWith('/') ? route.path : '$parent/${route.path}')
          : parent;
      if (route is GoRoute) paths.add(path);
      collect(route.routes, path);
    }
  }

  collect(router.configuration.routes, '');
  return paths;
}

Future<GoRouter> _pumpRegister(
  WidgetTester tester, {
  required Operator? operator,
  AccessMode accessMode = AccessMode.cashierAdmin,
  PosDatabase? database,
}) async {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
    disableAnimations: true,
  );
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  final sl = GetIt.asNewInstance();
  final db = database ?? PosDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await seedStore(db, operators: <Operator>[_operator(OperatorRole.supervisor)]);
  await registerStagingDependencies(
    tenant: DefaultModule.instance,
    locator: sl,
    databaseOverride: db,
  );

  final router = createPosRouter(
    navGuard: sl<PaymentNavGuard>(),
    environmentLabel: 'STAGING',
    chaosEnabled: false,
    initialLocation: Routes.register,
    initialAccessMode: accessMode,
    locator: sl,
  );
  await tester.pumpWidget(
    PosApp(
      router: router,
      environmentLabel: 'STAGING',
      chaosEnabled: false,
      sessionContext: sl<SessionContext>(),
      masterDataSync: sl<MasterDataSyncPort>(),
    ),
  );
  await tester.pumpAndSettle();
  sl<SessionContext>().setActiveOperator(operator);
  await tester.pumpAndSettle();
  return router;
}

Future<void> _go(WidgetTester tester, GoRouter router, String path) async {
  router.go(path);
  await tester.pumpAndSettle();
}

void main() {
  test('router registers only the declared routes', () {
    final production = createPosRouter(
      navGuard: PaymentNavGuard(),
      environmentLabel: 'PRODUCTION',
      chaosEnabled: false,
      locator: GetIt.asNewInstance(),
    );
    final staging = createPosRouter(
      navGuard: PaymentNavGuard(),
      environmentLabel: 'STAGING',
      chaosEnabled: true,
      chaosRouteBuilder: (_) => const SizedBox.shrink(),
      locator: GetIt.asNewInstance(),
    );
    expect(_registeredPaths(production), Routes.coreRoutes);
    expect(_registeredPaths(staging), Routes.stagingRoutes);
    expect(Routes.stagingRoutes.difference(Routes.openRoutes), const <String>{
      Routes.supervisor,
      Routes.resellerSales,
    });
  });

  final denied = <(String, Operator?, AccessMode)>[
    ('nobody is logged in', null, AccessMode.cashierAdmin),
    ('staff is logged in', _operator(OperatorRole.staff), AccessMode.cashierAdmin),
    ('a guest uses self-checkout', _operator(OperatorRole.guest), AccessMode.selfCheckout),
    (
      'a supervisor session is left open in self-checkout',
      _operator(OperatorRole.supervisor),
      AccessMode.selfCheckout,
    ),
  ];
  for (final (label, operator, accessMode) in denied) {
    testWidgets('direct supervisor links return to the register when $label', (tester) async {
      final router = await _pumpRegister(tester, operator: operator, accessMode: accessMode);
      for (final path in _registeredPaths(router).difference(Routes.openRoutes)) {
        await _go(tester, router, path);
        expect(find.byType(SupervisorConsoleScreen), findsNothing, reason: path);
        expect(find.byType(ResellerSalesScreen), findsNothing, reason: path);
        expect(find.byType(RegisterScreen), findsOneWidget, reason: path);
      }
    });
  }

  testWidgets('a logged-in supervisor can open the console', (tester) async {
    final router = await _pumpRegister(tester, operator: _operator(OperatorRole.supervisor));
    await _go(tester, router, Routes.supervisor);
    expect(find.byType(SupervisorConsoleScreen), findsOneWidget);
  });

  testWidgets('a supervisor PIN opens the console for staff once', (tester) async {
    final db = PosDatabase(NativeDatabase.memory());
    final router = await _pumpRegister(
      tester,
      operator: _operator(OperatorRole.staff),
      database: db,
    );
    await WalDao(db).saveExceptionEvent(
      const ExceptionEvent(
        id: 'review-1',
        type: ExceptionType.chargedAfterCancel,
        gatewayRef: 'ref-1',
        amountMinor: Money(48000, idr),
        status: ExceptionStatus.open,
        createdAtServerMs: 1,
      ),
    );
    await tester.tap(find.byIcon(LucideIcons.chevronDown).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('session-action-supervisor')));
    await tester.pumpAndSettle();
    for (final digit in const <String>['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey<String>('supervisor-authorize-btn')));
    await tester.pumpAndSettle();
    for (var i = 0; i < 10 && find.byType(SupervisorConsoleScreen).evaluate().isEmpty; i++) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 10)));
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.byType(SupervisorConsoleScreen), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('exception-cta-review-1')));
    await tester.pumpAndSettle();
    final review = await db.select(db.exceptionEvents).getSingle();
    expect(review.status, isNot(ExceptionStatus.open));
    expect(review.resolvedBySupervisorId, _operator(OperatorRole.supervisor).id);

    await _go(tester, router, Routes.register);
    await _go(tester, router, Routes.supervisor);
    expect(find.byType(SupervisorConsoleScreen), findsNothing);
    expect(find.byType(RegisterScreen), findsOneWidget);
  });
}
