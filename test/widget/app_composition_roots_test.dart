import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/edc/platform_channel_edc_adapter.dart';
import 'package:aegistill_mpos/adapters/edc/simulated_hal_edc_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/platform_connectivity_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/sandbox_payment_gateway_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:aegistill_mpos/adapters/printer/esc_pos_printer_adapter.dart';
import 'package:aegistill_mpos/adapters/printer/simulated_esc_pos_printer_adapter.dart';
import 'package:aegistill_mpos/adapters/security/platform_attestation_adapter.dart';
import 'package:aegistill_mpos/adapters/security/simulated_attestation_adapter.dart';
import 'package:aegistill_mpos/adapters/security/staging_process_lifecycle_adapter.dart';
import 'package:aegistill_mpos/core/di/production_di_registrar.dart';
import 'package:aegistill_mpos/core/di/staging_di_registrar.dart';
import 'package:aegistill_mpos/core/routing/aegis_route_shell_screen.dart';
import 'package:aegistill_mpos/core/routing/aegis_router.dart';
import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/routing/single_flight_nav_guard.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/ui/aegis_app.dart';
import 'package:aegistill_mpos/core/utils/fault_injection_registry.dart';
import 'package:aegistill_mpos/domain/fsm/idempotency_guard.dart';
import 'package:aegistill_mpos/domain/ledger/ledger_journal_engine.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';
import 'package:aegistill_mpos/ports/connectivity_port.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/payment_gateway_port.dart';
import 'package:aegistill_mpos/ports/process_lifecycle_port.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

void main() {
  const viewports = <Size>[Size(1180, 820), Size(390, 844)];

  group('Staging composition root', () {
    test('registers simulated adapters and FaultInjectionRegistry', () async {
      final sl = GetIt.asNewInstance();
      final db = AegisDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await registerStagingDependencies(locator: sl, databaseOverride: db);

      expect(sl.isRegistered<FaultInjectionRegistry>(), isTrue);
      expect(sl<DualClock>(), isNotNull);
      expect(sl<IdempotencyGuard>(), isNotNull);
      expect(sl<LedgerJournalEngine>(), isNotNull);
      expect(sl<WalRepositoryPort>(), isNotNull);
      expect(sl<PaymentGatewayPort>(), isA<SandboxPaymentGatewayAdapter>());
      expect(sl<EdcDriverPort>(), isA<SimulatedHalEdcAdapter>());
      expect(sl<ReceiptPrinterPort>(), isA<SimulatedEscPosPrinterAdapter>());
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
          final db = AegisDatabase(NativeDatabase.memory());
          addTearDown(db.close);
          await registerStagingDependencies(locator: sl, databaseOverride: db);
          final navGuard = sl<SingleFlightNavGuard>();
          final router = createAegisRouter(
            navGuard: navGuard,
            environmentLabel: 'STAGING',
            chaosEnabled: true,
            chaosRouteBuilder: (context) => AegisRouteShellScreen(
              routePath: AegisRoutes.chaos,
              title: 'Chaos Console',
              subtitle: 'Staging-only fault injection and telemetry route slot.',
              environmentLabel: 'STAGING',
              chaosEnabled: true,
              navGuard: navGuard,
            ),
          );

          await tester.pumpWidget(
            AegisApp(router: router, environmentLabel: 'STAGING', chaosEnabled: true),
          );
          await tester.pumpAndSettle();
          expect(find.text('Pre-Flight Boot'), findsOneWidget);
          expect(find.text('Chaos Console'), findsOneWidget);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));

          router.go(AegisRoutes.chaos);
          await tester.pumpAndSettle();
          expect(find.text('/chaos'), findsOneWidget);

          router.go(AegisRoutes.payment);
          await tester.pumpAndSettle();
          navGuard.phase = ActivePaymentPhase.authorizing;
          await tester.pumpAndSettle();
          router.go(AegisRoutes.register);
          await tester.pumpAndSettle();
          expect(find.text('LOCKED: AUTHORIZING'), findsOneWidget);

          navGuard.unlock();
          await tester.pumpAndSettle();
          router.go(AegisRoutes.register);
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
      final db = AegisDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await registerProductionDependencies(locator: sl, databaseOverride: db);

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
          final db = AegisDatabase(NativeDatabase.memory());
          addTearDown(db.close);
          await registerProductionDependencies(locator: sl, databaseOverride: db);
          final router = createAegisRouter(
            navGuard: sl<SingleFlightNavGuard>(),
            environmentLabel: 'PRODUCTION',
            chaosEnabled: false,
          );

          await tester.pumpWidget(
            AegisApp(router: router, environmentLabel: 'PRODUCTION', chaosEnabled: false),
          );
          await tester.pumpAndSettle();
          expect(find.text('Pre-Flight Boot'), findsOneWidget);
          expect(find.text('Chaos Console'), findsNothing);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));

          router.go(AegisRoutes.chaos);
          await tester.pumpAndSettle();
          expect(find.text('Route Not Available'), findsOneWidget);
        } finally {
          handle.dispose();
        }
      });
    }
  });
}
