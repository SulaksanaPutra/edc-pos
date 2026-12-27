import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/daos/master_data_dao.dart';
import 'package:aegistill_mpos/core/di/staging_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/enums/access_mode.dart';
import 'package:aegistill_mpos/domain/enums/catalog_category.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/screens/pos_register_screen.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

Future<void> _seedSelfCheckoutDb(AegisDatabase db) async {
  await MasterDataDao(db).upsertMasterData(
    catalogItems: const <CatalogItem>[
      CatalogItem(
        id: 'cat-sco-1',
        sku: 'BEV-ESP',
        name: 'Double Espresso',
        category: CatalogCategory.bev,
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
    final db = AegisDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedSelfCheckoutDb(db);
    await registerStagingDependencies(locator: sl, databaseOverride: db);

    final router = createAegisRouter(
      navGuard: sl<SingleFlightNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: true,
      initialLocation: AegisRoutes.register,
      initialAccessMode: AccessMode.selfCheckout,
      locator: sl,
    );

    await tester.pumpWidget(
      AegisApp(router: router, environmentLabel: 'STAGING', chaosEnabled: true),
    );
    await tester.pumpAndSettle();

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
    await tester.pumpAndSettle();

    // Verify 48x48dp Remove Item touch target removes the item
    final removeBtn = find.byTooltip('Remove Item');
    expect(removeBtn, findsOneWidget);
    expect(tester.getSize(removeBtn).width, greaterThanOrEqualTo(48));
    expect(tester.getSize(removeBtn).height, greaterThanOrEqualTo(48));
    await tester.tap(removeBtn);
    await tester.pumpAndSettle();
    expect(find.text('Scan your first item to begin'), findsOneWidget);

    // Re-add item and tap Pay Now -> opens Select Payment Method (cashless)
    await tester.tap(find.text('Double Espresso'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
    await tester.pumpAndSettle();

    expect(find.text('Select Payment Method'), findsOneWidget);
    expect(find.text('Card (Tap or Insert)'), findsOneWidget);
    expect(find.text('QRIS / E-Wallet'), findsOneWidget);
    expect(find.text('Cash'), findsNothing);
  });

  testWidgets('Assistance Mode -> Supervisor PIN unlock transitions to Staff Login (/boot)', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final sl = GetIt.asNewInstance();
    final db = AegisDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await _seedSelfCheckoutDb(db);
    await registerStagingDependencies(locator: sl, databaseOverride: db);

    // Confirm seeded supervisor exists in WAL
    final ops = await sl<WalRepositoryPort>().getActiveOperators();
    expect(ops.any((Operator o) => o.role == OperatorRole.supervisor), isTrue);

    final router = createAegisRouter(
      navGuard: sl<SingleFlightNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: true,
      initialLocation: AegisRoutes.register,
      initialAccessMode: AccessMode.selfCheckout,
      locator: sl,
    );

    await tester.pumpWidget(
      AegisApp(router: router, environmentLabel: 'STAGING', chaosEnabled: true),
    );
    await tester.pumpAndSettle();

    // Customer taps Need Help -> notifies attendant -> sees reassuring banner
    await tester.tap(find.byKey(const ValueKey<String>('self-checkout-need-help-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Attendant Assistance Needed'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey<String>('assistance-notify-btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey<String>('assistance-notified-banner')), findsOneWidget);

    // Staff taps Attendant Unlock -> enters Supervisor PIN 123456 -> unlocks /boot
    await tester.tap(find.byKey(const ValueKey<String>('assistance-attendant-unlock-btn')));
    await tester.pumpAndSettle();

    for (final digit in const <String>['1', '2', '3', '4', '5', '6']) {
      await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$digit')));
      await tester.pump();
    }
    await tester.tap(find.byKey(const ValueKey<String>('supervisor-authorize-btn')));
    await tester.pumpAndSettle();

    expect(find.byType(OpenShiftScreen), findsOneWidget);
  });
}
