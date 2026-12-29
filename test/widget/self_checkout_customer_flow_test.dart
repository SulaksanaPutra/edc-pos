import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/master_data_dao.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/routing/single_flight_nav_guard.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/pos_register/presentation/screens/pos_register_screen.dart';
import 'package:pos/ports/wal_repository_port.dart';

Future<void> _seedSelfCheckoutDb(PosDatabase db) async {
  await MasterDataDao(db).upsertMasterData(
    catalogItems: const <CatalogItem>[
      CatalogItem(
        id: 'cat-sco-1',
        sku: 'BEV-ESP',
        name: 'Double Espresso',
        categoryId: 'cat-bev',
        categoryName: 'Beverages',
        unitPriceMinor: 32000,
        stockCount: 40,
      ),
    ],
    operators: const <Operator>[
      Operator(
        id: 'op-sup-01',
        displayName: 'Made Wijaya',
        shortName: 'Made W.',
        role: OperatorRole.supervisor,
        pinHash: 'sha256:supervisor_demo_pin_hash_01',
      ),
    ],
  );
}

void main() {
  testWidgets('Self-Checkout end-to-end customer flow: Start -> Add -> Remove -> Pay Now', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final sl = GetIt.asNewInstance();
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedSelfCheckoutDb(db);
    await registerStagingDependencies(locator: sl, databaseOverride: db);

    final router = createPosRouter(
      navGuard: sl<SingleFlightNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: true,
      initialLocation: Routes.register,
      initialAccessMode: AccessMode.selfCheckout,
      locator: sl,
    );

    await tester.pumpWidget(
      PosApp(router: router, environmentLabel: 'STAGING', chaosEnabled: true),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Launches directly into customer Self-Checkout without PIN
    expect(find.byType(PosRegisterScreen), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('self-checkout-welcome-bar')), findsOneWidget);
    expect(find.text('Your Basket'), findsOneWidget);
    expect(find.text('Scan your first item to begin'), findsOneWidget);
    expect(find.text('Pay Now'), findsOneWidget);
    expect(find.text('Hold Order'), findsNothing);
    expect(find.text('Split Payment'), findsNothing);

    // Tap catalog item to add to basket
    await tester.tap(find.text('Double Espresso'));
    await tester.pump(const Duration(milliseconds: 300));

    // Verify 48x48dp Remove Item touch target removes the item
    final removeBtn = find.byTooltip('Remove Item');
    expect(removeBtn, findsOneWidget);
    expect(tester.getSize(removeBtn).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(removeBtn).height, greaterThanOrEqualTo(48));
    await tester.tap(removeBtn);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Scan your first item to begin'), findsOneWidget);

    // Re-add item and tap Pay Now -> opens Select Payment Method (cashless)
    await tester.tap(find.text('Double Espresso'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Select Payment Method'), findsOneWidget);
    expect(find.text('Card'), findsOneWidget);
    expect(find.text('QRIS'), findsOneWidget);
    expect(find.text('Virtual Account'), findsOneWidget);
    expect(find.text('Cash'), findsNothing);
  });

  testWidgets('Assistance Mode -> Supervisor PIN unlock transitions to Staff Login (/boot)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final sl = GetIt.asNewInstance();
    final db = PosDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedSelfCheckoutDb(db);
    await registerStagingDependencies(locator: sl, databaseOverride: db);

    // Confirm seeded supervisor exists in WAL
    final ops = await sl<WalRepositoryPort>().getActiveOperators();
    expect(ops.any((Operator o) => o.role == OperatorRole.supervisor), isTrue);

    final router = createPosRouter(
      navGuard: sl<SingleFlightNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: true,
      initialLocation: Routes.register,
      initialAccessMode: AccessMode.selfCheckout,
      locator: sl,
    );

    await tester.pumpWidget(
      PosApp(router: router, environmentLabel: 'STAGING', chaosEnabled: true),
    );
    await tester.pump(const Duration(milliseconds: 300));

    // Customer taps Need Help -> notifies attendant -> sees reassuring banner
    await tester.tap(find.byKey(const ValueKey<String>('self-checkout-need-help-btn')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Attendant Assistance Needed'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('assistance-notify-btn')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey<String>('assistance-notified-banner')), findsOneWidget);

    // Staff taps Staff Login -> goes straight to PIN -> enters Supervisor PIN 123456 -> unlocks /boot
    await tester.tap(find.byKey(const ValueKey<String>('assistance-attendant-unlock-btn')));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('EOD Variance Approved'), findsNothing);
    expect(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')), findsNothing);
    expect(find.text('Enter Supervisor PIN'), findsOneWidget);

    for (final digit in const <String>['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey<String>('supervisor-authorize-btn')));
    await tester.pumpAndSettle();

    expect(find.byType(OpenShiftScreen), findsOneWidget);
  });
}
