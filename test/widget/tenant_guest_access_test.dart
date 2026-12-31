import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/capabilities/active_tenant_capabilities.dart';
import 'package:pos/core/capabilities/context/payment_rail_context.dart';
import 'package:pos/core/di/shared_di_registrar.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/tenants/tenant_resolver.dart';

void main() {
  for (final module in TenantResolver.registeredModules) {
    final profile = module.profile;

    testWidgets('${profile.id}: self-checkout guests cannot split a payment', (tester) async {
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final sl = GetIt.asNewInstance();
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await registerStagingDependencies(locator: sl, databaseOverride: db);
      sl
        ..unregister<ActiveTenantCapabilities>()
        ..registerSingleton<ActiveTenantCapabilities>(
          buildActiveTenantCapabilities(tenant: module, locator: sl, bffDio: Dio()),
        );

      final router = createPosRouter(
        navGuard: sl<PaymentNavGuard>(),
        environmentLabel: 'STAGING',
        chaosEnabled: false,
        initialLocation: Routes.register,
        initialAccessMode: AccessMode.selfCheckout,
        locator: sl,
      );
      await tester.pumpWidget(
        PosApp(
          router: router,
          environmentLabel: 'STAGING',
          chaosEnabled: false,
          palette: profile.palette,
          copy: profile.copy,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('cart-charge-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('cart-split-payment-btn')), findsNothing);
    });

    test('${profile.id}: self-checkout guests are never offered cash', () {
      final capabilities = buildActiveTenantCapabilities(tenant: module);
      final context = PaymentRailContext(
        accessMode: AccessMode.selfCheckout,
        copy: profile.copy,
        isOnline: true,
        isEdcConnected: true,
        isOfflineCapReached: false,
      );
      final guestTenders = capabilities.enabledPaymentRails
          .where((rail) => rail.evaluateAvailability(context).visible)
          .map((rail) => rail.tenderType);

      expect(guestTenders, isNotEmpty);
      expect(guestTenders, isNot(contains(TenderType.cash)));
    });
  }
}
