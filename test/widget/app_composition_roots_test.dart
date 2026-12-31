import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/edc/platform_channel_edc_adapter.dart';
import 'package:pos/adapters/edc/remote_http_edc_adapter.dart';
import 'package:pos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:pos/adapters/gateway/platform_connectivity_adapter.dart';
import 'package:pos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:pos/adapters/printer/esc_pos_printer_adapter.dart';
import 'package:pos/adapters/printer/remote_http_printer_adapter.dart';
import 'package:pos/adapters/security/platform_attestation_adapter.dart';
import 'package:pos/adapters/security/production_process_lifecycle_adapter.dart';
import 'package:pos/adapters/security/simulated_attestation_adapter.dart';
import 'package:pos/adapters/security/staging_process_lifecycle_adapter.dart';
import 'package:pos/core/di/production_di_registrar.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/route_fallback_screen.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/fsm/idempotency_guard.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/process_lifecycle_port.dart';
import 'package:pos/ports/receipt_printer_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:pos/tenants/default/default_module.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

Finder _fallbackScreen(String routePath, String title) => find.byWidgetPredicate(
  (widget) =>
      widget is RouteFallbackScreen && widget.routePath == routePath && widget.title == title,
);

void main() {
  const viewports = <Size>[Size(1180, 820), Size(390, 844)];

  group('Staging composition root', () {
    test('registers remote API/HAL adapters and FaultInjectionRegistry', () async {
      final sl = GetIt.asNewInstance();
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await seedStore(db);

      await registerStagingDependencies(
        tenant: DefaultModule.instance,
        locator: sl,
        databaseOverride: db,
      );

      expect(sl.isRegistered<FaultInjectionRegistry>(), isTrue);
      expect(sl<DualClock>(), isNotNull);
      expect(sl<IdempotencyGuard>(), isNotNull);
      expect(sl<LedgerJournalEngine>(), isNotNull);
      expect(sl<WalRepositoryPort>(), isNotNull);
      expect(sl<PaymentGatewayPort>(), isA<CloudBffGatewayAdapter>());
      expect(sl<EdcDriverPort>(), isA<RemoteHttpEdcAdapter>());
      expect(sl<ReceiptPrinterPort>(), isA<RemoteHttpPrinterAdapter>());
      expect(sl<AttestationPort>(), isA<SimulatedAttestationAdapter>());
      expect(sl<ConnectivityPort>(), isA<SimulatedConnectivityAdapter>());
      expect(sl<ProcessLifecyclePort>(), isA<StagingProcessLifecycleAdapter>());
    });

    for (final size in viewports) {
      testWidgets('boots /chaos route and enforces nav lock at ${size.width}x${size.height}', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        try {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          final sl = GetIt.asNewInstance();
          final db = PosDatabase(NativeDatabase.memory());
          addTearDown(db.close);
          await seedStore(db);
          await registerStagingDependencies(
            tenant: DefaultModule.instance,
            locator: sl,
            databaseOverride: db,
          );
          final navGuard = sl<PaymentNavGuard>();
          final router = createPosRouter(
            navGuard: navGuard,
            environmentLabel: 'STAGING',
            chaosEnabled: true,
            chaosRouteBuilder: (context) => RouteFallbackScreen(
              routePath: Routes.chaos,
              title: 'Chaos Console',
              subtitle: 'Staging-only fault injection and telemetry route slot.',
              environmentLabel: 'STAGING',
              chaosEnabled: true,
              navGuard: navGuard,
            ),
          );

          await tester.pumpWidget(
            PosApp(
              router: router,
              environmentLabel: 'STAGING',
              chaosEnabled: true,
              sessionContext: sl<SessionContext>(),
              masterDataSync: sl<MasterDataSyncPort>(),
            ),
          );
          await tester.pumpAndSettle();
          expect(_fallbackScreen(Routes.boot, 'Boot'), findsOneWidget);
          expect(find.text('Chaos Console'), findsOneWidget);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));

          router.go(Routes.chaos);
          await tester.pumpAndSettle();
          expect(find.text('/chaos'), findsOneWidget);

          router.go(Routes.payment);
          await tester.pumpAndSettle();
          navGuard.phase = ActivePaymentPhase.authorizing;
          await tester.pumpAndSettle();
          router.go(Routes.register);
          await tester.pumpAndSettle();
          expect(find.text('Payment in progress'), findsOneWidget);

          navGuard.unlock();
          await tester.pumpAndSettle();
          router.go(Routes.register);
          await tester.pumpAndSettle();
          expect(find.text('/register'), findsOneWidget);
        } finally {
          handle.dispose();
        }
      });
    }
  });

  group('Production composition root', () {
    test('registers exclusively production adapters without FaultInjectionRegistry', () async {
      final sl = GetIt.asNewInstance();
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await seedStore(db);

      await registerProductionDependencies(
        tenant: DefaultModule.instance,
        locator: sl,
        databaseOverride: db,
      );

      expect(sl.isRegistered<FaultInjectionRegistry>(), isFalse);
      expect(sl<DualClock>(), isNotNull);
      expect(sl<WalRepositoryPort>(), isNotNull);
      expect(sl<PaymentGatewayPort>(), isA<CloudBffGatewayAdapter>());
      expect(sl<EdcDriverPort>(), isA<PlatformChannelEdcAdapter>());
      expect(sl<ReceiptPrinterPort>(), isA<EscPosPrinterAdapter>());
      expect(sl<AttestationPort>(), isA<PlatformAttestationAdapter>());
      expect(sl<ConnectivityPort>(), isA<PlatformConnectivityAdapter>());
      expect(sl<ProcessLifecyclePort>(), isA<ProductionProcessLifecycleAdapter>());
    });

    for (final size in viewports) {
      testWidgets('omits /chaos route and renders cleanly at ${size.width}x${size.height}', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        try {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);

          final sl = GetIt.asNewInstance();
          final db = PosDatabase(NativeDatabase.memory());
          addTearDown(db.close);
          await seedStore(db);
          await registerProductionDependencies(
            tenant: DefaultModule.instance,
            locator: sl,
            databaseOverride: db,
          );
          final router = createPosRouter(
            navGuard: sl<PaymentNavGuard>(),
            environmentLabel: 'PRODUCTION',
            chaosEnabled: false,
          );

          await tester.pumpWidget(
            PosApp(
              router: router,
              environmentLabel: 'PRODUCTION',
              chaosEnabled: false,
              sessionContext: sl<SessionContext>(),
              masterDataSync: sl<MasterDataSyncPort>(),
            ),
          );
          await tester.pumpAndSettle();
          expect(_fallbackScreen(Routes.boot, 'Boot'), findsOneWidget);
          expect(find.text('Chaos Console'), findsNothing);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));

          router.go(Routes.chaos);
          await tester.pumpAndSettle();
          expect(find.text('Page Not Available'), findsOneWidget);
        } finally {
          handle.dispose();
        }
      });
    }
  });
}
