import 'dart:convert';

import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/adapters/edc/simulated_hal_edc_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:aegistill_mpos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:aegistill_mpos/core/routing/aegis_app_route_hosts.dart';
import 'package:aegistill_mpos/core/routing/aegis_routes.dart';
import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_qr_canvas.dart';
import 'package:aegistill_mpos/core/utils/fault_injection_registry.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_breakdown.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:aegistill_mpos/ports/connectivity_port.dart';
import 'package:aegistill_mpos/ports/edc_driver_port.dart';
import 'package:aegistill_mpos/ports/payment_gateway_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

final class _StatefulMockoonHttpAdapter implements HttpClientAdapter {
  _StatefulMockoonHttpAdapter({this.disconnected = false});

  bool disconnected;
  final Map<String, String> intentStates = <String, String>{};
  int authorizeCalls = 0;
  int statusCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (disconnected) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        message: 'Mockoon server unreachable (connection refused)',
      );
    }

    if (options.method == 'POST' && options.path == '/v1/payments/authorize') {
      authorizeCalls += 1;
      final body = options.data as Map<String, Object?>;
      final intentId = 'qris-mock-$authorizeCalls';
      intentStates[intentId] = 'PENDING';
      final amount = body['amountMinor'];
      final orderId = body['orderId'];
      return _json(<String, Object?>{
        'gatewayIntentId': intentId,
        'state': 'PENDING',
        'serverEventSeq': 1,
        'qrPayload': '00020101021226610014ID.CO.QRIS.WWW54${amount}62180114${orderId}6304ABCD',
      });
    }

    if (options.method == 'GET' && options.path.endsWith('/status')) {
      statusCalls += 1;
      final segments = options.path.split('/');
      final intentId = segments[segments.length - 2];
      final currentState = intentStates[intentId] ?? 'PENDING';
      return _json(<String, Object?>{
        'gatewayIntentId': intentId,
        'state': currentState,
        'serverEventSeq': currentState == 'PAID' ? 2 : 1,
        'approvalCode': currentState == 'PAID' ? 'APPR-MOCK-77' : null,
        'rrn': currentState == 'PAID' ? 'RRN-MOCK-8899' : null,
      });
    }

    return _json(<String, Object?>{'errorCode': 'NOT_FOUND'}, statusCode: 404);
  }

  ResponseBody _json(Map<String, Object?> body, {int statusCode = 200}) {
    return ResponseBody.fromString(
      jsonEncode(body),
      statusCode,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

CartState _cartWithTotal(int totalMinor) {
  return CartState(
    pricing: OrderPricingBreakdown(
      subtotalMinor: totalMinor,
      discountMode: DiscountMode.none,
      discountMinor: 0,
      netTaxableMinor: totalMinor,
      taxMinor: 0,
      preRoundingTotalMinor: totalMinor,
      cashRoundingMinor: 0,
      totalMinor: totalMinor,
      mdrMinor: 0,
      hasCashTender: false,
    ),
  );
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<({GetIt sl, AegisDatabase db, AegisAppRouteCoordinator coordinator, GoRouter router})>
  buildHarness({
    required PaymentGatewayPort gateway,
    required EdcDriverPort edcDriver,
    required TenderType tender,
    int totalMinor = 48000,
  }) async {
    final sl = GetIt.asNewInstance();
    final db = AegisDatabase(NativeDatabase.memory());
    final wal = WalRepositoryImpl(db);
    final clock = FakeDualClock();

    await db.customInsert(
      'INSERT OR REPLACE INTO terminal_configs '
      '(terminal_id, store_name, branch_code, register_label, default_float_minor, inventory_tracking_enabled) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString('TERM-TEST-01'),
        Variable.withString('Test Store'),
        Variable.withString('BR-01'),
        Variable.withString('Register 01'),
        Variable.withInt(1000000),
        Variable.withInt(1),
      ],
    );

    const operator = Operator(
      id: 'op-test-01',
      displayName: 'Test Cashier',
      shortName: 'Test C.',
      role: OperatorRole.cashier,
      pinHash: 'sha256:test',
    );
    await db.customInsert(
      'INSERT OR REPLACE INTO operators '
      '(id, display_name, short_name, role, pin_hash, is_active) '
      'VALUES (?, ?, ?, ?, ?, ?)',
      variables: <Variable<Object>>[
        Variable.withString(operator.id),
        Variable.withString(operator.displayName),
        Variable.withString(operator.shortName),
        Variable.withString(operator.role.wireValue),
        Variable.withString(operator.pinHash),
        Variable.withInt(1),
      ],
    );
    final shift = ShiftSession(
      id: 'shift-test-01',
      terminalId: 'TERM-TEST-01',
      batchNumber: 1,
      batchStatus: BatchStatus.open,
      ownerOperatorId: operator.id,
      activeOperatorId: operator.id,
      openingFloatMinor: 1000000,
      status: ShiftStatus.open,
      openedAtServerMs: clock.serverSyncedMs,
      openedAtMonotonicMs: clock.monotonicMs,
    );
    await wal.saveShiftSession(shift);

    sl
      ..registerSingleton<WalRepositoryPort>(wal)
      ..registerSingleton<DualClock>(clock)
      ..registerSingleton<PaymentGatewayPort>(gateway)
      ..registerSingleton<EdcDriverPort>(edcDriver)
      ..registerSingleton<ConnectivityPort>(SimulatedConnectivityAdapter());

    final coordinator = AegisAppRouteCoordinator()
      ..activeOperator = operator
      ..activeShift = shift
      ..setPendingCart(_cartWithTotal(totalMinor), tender);

    final router = GoRouter(
      initialLocation: AegisRoutes.payment,
      routes: <RouteBase>[
        GoRoute(
          path: AegisRoutes.payment,
          builder: (_, _) => PaymentRouteHost(locator: sl, coordinator: coordinator),
        ),
        GoRoute(
          path: AegisRoutes.receipt,
          builder: (_, _) => const Scaffold(
            body: Center(child: Text('RECEIPT_SETTLED', key: ValueKey<String>('receipt-marker'))),
          ),
        ),
        GoRoute(
          path: AegisRoutes.register,
          builder: (_, _) => const Scaffold(body: Center(child: Text('REGISTER'))),
        ),
      ],
    );

    return (sl: sl, db: db, coordinator: coordinator, router: router);
  }

  testWidgets(
    'QRIS PaymentRouteHost renders AegisQrCanvas from Mockoon and only settles after trigger flips PENDING -> PAID',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(dio: dio, clock: FakeDualClock());
      final edc = SimulatedHalEdcAdapter(faultRegistry: FaultInjectionRegistry());

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.qris);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(MaterialApp.router(theme: AegisTheme.light, routerConfig: h.router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(mockoon.authorizeCalls, 1);
      expect(find.byType(AegisQrCanvas), findsOneWidget);
      expect(find.text('Intent: qris-mock-1'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);

      // Polling while PENDING must NOT force local PAID state
      await tester.tap(find.byKey(const ValueKey<String>('qris-check-status-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(mockoon.statusCalls, 1);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);
      expect(h.coordinator.recordedHistory, isEmpty);

      // External Mockoon trigger flips intent to PAID -> auto-poll settles and routes to /receipt
      mockoon.intentStates['qris-mock-1'] = 'PAID';
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsOneWidget);
      expect(h.coordinator.recordedHistory, hasLength(1));
      expect(h.coordinator.recordedHistory.first.authCode, 'APPR-MOCK-77');
      expect(h.coordinator.recordedHistory.first.rrn, 'RRN-MOCK-8899');
    },
  );

  testWidgets(
    'QRIS PaymentRouteHost stays in gateway error state with zero fallback QR when Mockoon is disconnected',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter(disconnected: true);
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(dio: dio, clock: FakeDualClock());
      final edc = SimulatedHalEdcAdapter(faultRegistry: FaultInjectionRegistry());

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.qris);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(MaterialApp.router(theme: AegisTheme.light, routerConfig: h.router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(AegisQrCanvas), findsNothing);
      expect(find.byKey(const ValueKey<String>('qris-awaiting-gateway')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('qris-gateway-error-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);
      expect(h.coordinator.recordedHistory, isEmpty);
    },
  );

  testWidgets(
    'EDC PaymentRouteHost streams SimulatedHalEdcAdapter phases and settles with real approval metadata',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(dio: dio, clock: FakeDualClock());
      final edc = SimulatedHalEdcAdapter(
        faultRegistry: FaultInjectionRegistry(),
        stepDelay: const Duration(milliseconds: 100),
      );

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.edcCard);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(MaterialApp.router(theme: AegisTheme.light, routerConfig: h.router));
      await tester.pump();
      expect(find.text('Waiting for Card'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 110));
      expect(find.text('Reading Chip: Do Not Remove'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 110));
      expect(find.text('Authorizing with Card Issuer'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 110));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsOneWidget);
      expect(h.coordinator.recordedHistory, hasLength(1));
      expect(h.coordinator.recordedHistory.first.authCode, 'APX-000001');
      expect(h.coordinator.recordedHistory.first.rrn, '000001');
      expect(h.coordinator.recordedHistory.first.maskedPan, contains('1114'));
    },
  );

  testWidgets(
    'EDC PaymentRouteHost surfaces disconnected fault and never settles locally when simulator is disconnected',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(dio: dio, clock: FakeDualClock());
      final edc = SimulatedHalEdcAdapter(faultRegistry: FaultInjectionRegistry())
        ..setDisconnected(disconnected: true);

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.edcCard);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(MaterialApp.router(theme: AegisTheme.light, routerConfig: h.router));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byKey(const ValueKey<String>('edc-fault-banner')), findsOneWidget);
      expect(find.textContaining('disconnected'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);
      expect(h.coordinator.recordedHistory, isEmpty);
    },
  );
}
