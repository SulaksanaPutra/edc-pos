import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/order_reversal_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/edc/simulated_hal_edc_adapter.dart';
import 'package:pos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:pos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/payment_route_host.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_qr_canvas.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/supervisor_console/presentation/bloc/supervisor_console_bloc.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';

import '../unit/support/store_money_fixtures.dart';

final class _StatefulMockoonHttpAdapter implements HttpClientAdapter {
  _StatefulMockoonHttpAdapter({this.disconnected = false});

  bool disconnected;
  void Function()? onCharge;
  final Map<String, String> intentStates = <String, String>{};
  int authorizeCalls = 0;
  int statusCalls = 0;
  final List<String> cancelledCodes = <String>[];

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
      onCharge?.call();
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
        'vaNumber': '88010001',
        'vaBank': 'BCA',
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

    if (options.method == 'POST' && options.path.endsWith('/void')) {
      final segments = options.path.split('/');
      final intentId = segments[segments.length - 2];
      cancelledCodes.add(intentId);
      intentStates[intentId] = 'REVERSED';
      return _json(<String, Object?>{
        'gatewayIntentId': intentId,
        'state': 'REVERSED',
        'serverEventSeq': 3,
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

CloudBffGatewayAdapter _mockGateway(_StatefulMockoonHttpAdapter mockoon) => CloudBffGatewayAdapter(
  storeSettings: const FixedStoreSettings(),
  dio: Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon,
  clock: FakeDualClock(),
);

CartState _cartWithTotal(int totalMinor, {Booking? activeBooking}) {
  return CartState(
    activeBooking: activeBooking,
    pricing: OrderPricingBreakdown(
      depositPaidMinor: zeroIdr,
      tax: idrTax,
      subtotalMinor: Money(totalMinor, idr),
      discountMode: DiscountMode.none,
      discountMinor: zeroIdr,
      netTaxableMinor: Money(totalMinor, idr),
      taxMinor: zeroIdr,
      preRoundingTotalMinor: Money(totalMinor, idr),
      cashRoundingMinor: zeroIdr,
      totalMinor: Money(totalMinor, idr),
      mdrMinor: zeroIdr,
      hasCashTender: false,
    ),
  );
}

Future<void> _leavePayment(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
}

final class _UnusedGateway extends Fake implements PaymentGatewayPort {}

final class _ManualEdc extends Fake implements EdcDriverPort {
  final StreamController<EdcFrame> frames = StreamController<EdcFrame>();
  int cancelCount = 0;
  void Function()? onCharge;

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) {
    onCharge?.call();
    return frames.stream;
  }

  @override
  Future<void> cancelActiveSale() async => cancelCount++;
}

final class _RecordingCheckInPort implements BookingCheckInPort {
  final List<(String, String?)> calls = <(String, String?)>[];

  @override
  Future<Result<Object>> confirmCheckIn({required String bookingCode, String? orderId}) async {
    calls.add((bookingCode, orderId));
    return Ok<Object>(bookingCode);
  }
}

void main() {
  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  Future<({GetIt sl, PosDatabase db, AppRouteCoordinator coordinator, GoRouter router})>
  buildHarness({
    required PaymentGatewayPort gateway,
    required EdcDriverPort edcDriver,
    required TenderType tender,
    int totalMinor = 48000,
  }) async {
    final sl = GetIt.asNewInstance();
    final db = PosDatabase(NativeDatabase.memory());
    final wal = WalDao(db);
    final clock = FakeDualClock();

    await seedStore(db);

    const operator = Operator(
      id: 'op-test-01',
      displayName: 'Test Cashier',
      shortName: 'Test C.',
      role: OperatorRole.staff,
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
      openingFloatMinor: const Money(1000000, idr),
      status: ShiftStatus.open,
      openedAtServerMs: clock.serverSyncedMs,
      openedAtMonotonicMs: clock.monotonicMs,
    );
    await wal.saveShiftSession(shift);

    sl
      ..registerSingleton<WalRepositoryPort>(wal)
      ..registerSingleton<PinAttemptLog>(PinAttemptLog())
      ..registerSingleton<DualClock>(clock)
      ..registerSingleton<PaymentGatewayPort>(gateway)
      ..registerSingleton<EdcDriverPort>(edcDriver)
      ..registerSingleton<ConnectivityPort>(SimulatedConnectivityAdapter());

    final coordinator =
        AppRouteCoordinator(sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig))
          ..activeOperator = operator
          ..activeShift = shift
          ..setPendingCart(_cartWithTotal(totalMinor), tender);

    final router = GoRouter(
      initialLocation: Routes.payment,
      routes: <RouteBase>[
        GoRoute(
          path: Routes.payment,
          builder: (_, _) => PaymentRouteHost(locator: sl, coordinator: coordinator),
        ),
        GoRoute(
          path: Routes.receipt,
          builder: (_, _) => const Scaffold(
            body: Center(child: Text('RECEIPT_SETTLED', key: ValueKey<String>('receipt-marker'))),
          ),
        ),
        GoRoute(
          path: Routes.register,
          builder: (_, _) => const Scaffold(body: Center(child: Text('REGISTER'))),
        ),
      ],
    );

    return (sl: sl, db: db, coordinator: coordinator, router: router);
  }

  testWidgets(
    'QRIS PaymentRouteHost renders PosQrCanvas from Mockoon and only settles after trigger flips PENDING -> PAID',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        clock: FakeDualClock(),
      );
      final edc = SimulatedHalEdcAdapter(currency: idr, faultRegistry: FaultInjectionRegistry());

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.qris);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(
        MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(mockoon.authorizeCalls, 1);
      expect(find.byType(PosQrCanvas), findsOneWidget);
      expect(find.text('Intent: qris-mock-1'), findsNothing);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);

      await tester.tap(find.byKey(const ValueKey<String>('qris-check-status-btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(mockoon.statusCalls, 1);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);
      expect(h.coordinator.recordedHistory, isEmpty);

      mockoon.intentStates['qris-mock-1'] = 'PAID';
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsOneWidget);
      expect(h.coordinator.recordedHistory, hasLength(1));
      expect(h.coordinator.recordedHistory.first.authCode, 'APPR-MOCK-77');
      expect(h.coordinator.recordedHistory.first.rrn, 'RRN-MOCK-8899');
      final order = await h.db.select(h.db.orders).getSingle();
      expect(order.id, h.coordinator.lastOrderId);
      expect(order.status, OrderStatus.paid);
      expect(order.version, h.coordinator.lastOrder?.version);
      final leg = await h.db.select(h.db.paymentLegs).getSingle();
      expect(leg.fsmState, PaymentLegState.paid);
      expect(leg.gatewayIntentId, 'qris-mock-1');
      expect(leg.approvalCode, 'APPR-MOCK-77');
      expect(await h.db.select(h.db.ledgerEntries).get(), hasLength(2));
    },
  );

  testWidgets('a Lumina appointment is checked in once, only after payment succeeds', (
    tester,
  ) async {
    final mockoon = _StatefulMockoonHttpAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
    final h = await buildHarness(
      gateway: CloudBffGatewayAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        clock: FakeDualClock(),
      ),
      edcDriver: SimulatedHalEdcAdapter(currency: idr, faultRegistry: FaultInjectionRegistry()),
      tender: TenderType.qris,
    );
    addTearDown(() async {
      h.router.dispose();
      await h.db.close();
    });
    final checkIn = _RecordingCheckInPort();
    h.sl.registerSingleton<BookingCheckInPort>(checkIn);
    const appointment = LuminaBooking(
      code: 'APT-104',
      clientName: 'Maya Kartika',
      stylistName: 'Nadia',
      serviceName: 'Balayage Color',
      timeSlot: '10:30 AM',
      price: Money(48000, idr),
      statusLabel: 'Confirmed',
    );
    h.coordinator.setPendingCart(
      _cartWithTotal(48000, activeBooking: appointment.toBooking()),
      TenderType.qris,
    );

    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(mockoon.authorizeCalls, 1);
    expect(checkIn.calls, isEmpty);

    mockoon.intentStates['qris-mock-1'] = 'PAID';
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey<String>('receipt-marker')), findsOneWidget);
    expect(checkIn.calls, <(String, String?)>[('APT-104', h.coordinator.lastOrderId)]);
  });

  for (final size in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets('a split shows its QR and finishes once the customer pays at $size', (
      tester,
    ) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final mockoon = _StatefulMockoonHttpAdapter();
      final h = await buildHarness(
        gateway: _mockGateway(mockoon),
        edcDriver: SimulatedHalEdcAdapter(currency: idr, faultRegistry: FaultInjectionRegistry()),
        tender: TenderType.cash,
      );
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });
      h.coordinator.setPendingCart(_cartWithTotal(48000), TenderType.cash, isSplit: true);
      await tester.pumpWidget(
        MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
      );
      await tester.pumpAndSettle();
      tester.element(find.byType(SplitTenderOrchestratorModal)).read<CheckoutStagingBloc>()
        ..add(const CheckoutStagingTenderLegAdded(TenderType.cash, amountMinor: 20000))
        ..add(const CheckoutStagingTenderLegAdded(TenderType.qris, amountMinor: 28000));
      await tester.pumpAndSettle();
      final payButton = find.byKey(const ValueKey<String>('split-lock-and-pay-btn'));
      await tester.ensureVisible(payButton);
      await tester.tap(payButton);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      expect(find.byKey(const ValueKey<String>('qris-dynamic-qr-canvas')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('saga-step-capsule-1')), findsOneWidget);
      expect(mockoon.authorizeCalls, 1);

      mockoon.intentStates['qris-mock-1'] = 'PAID';
      final check = find.byKey(const ValueKey<String>('qris-check-status-btn'));
      await tester.ensureVisible(check);
      await tester.tap(check);
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsOneWidget);
      expect(mockoon.cancelledCodes, isEmpty);
    });
  }

  testWidgets('leaving a split while its QR is open cancels the QR', (tester) async {
    final mockoon = _StatefulMockoonHttpAdapter();
    final h = await buildHarness(
      gateway: _mockGateway(mockoon),
      edcDriver: SimulatedHalEdcAdapter(currency: idr, faultRegistry: FaultInjectionRegistry()),
      tender: TenderType.cash,
    );
    addTearDown(() async {
      h.router.dispose();
      await h.db.close();
    });
    h.coordinator.setPendingCart(_cartWithTotal(48000), TenderType.cash, isSplit: true);
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
    );
    await tester.pumpAndSettle();
    tester.element(find.byType(SplitTenderOrchestratorModal)).read<CheckoutStagingBloc>()
      ..add(const CheckoutStagingTenderLegAdded(TenderType.cash, amountMinor: 20000))
      ..add(const CheckoutStagingTenderLegAdded(TenderType.qris, amountMinor: 28000));
    await tester.pumpAndSettle();
    final payButton = find.byKey(const ValueKey<String>('split-lock-and-pay-btn'));
    await tester.ensureVisible(payButton);
    await tester.tap(payButton);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
    await _leavePayment(tester);
    expect(mockoon.cancelledCodes, <String>['qris-mock-1']);
  });

  testWidgets('a split receipt and history use the saved order number', (tester) async {
    tester.view
      ..physicalSize = const Size(1180, 820)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final h = await buildHarness(
      gateway: _UnusedGateway(),
      edcDriver: SimulatedHalEdcAdapter(currency: idr, faultRegistry: FaultInjectionRegistry()),
      tender: TenderType.cash,
    );
    addTearDown(() async {
      h.router.dispose();
      await h.db.close();
    });
    h.coordinator.setPendingCart(_cartWithTotal(48000), TenderType.cash, isSplit: true);
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
    );
    await tester.pumpAndSettle();
    final modal = tester.element(find.byType(SplitTenderOrchestratorModal));
    modal.read<CheckoutStagingBloc>()
      ..add(const CheckoutStagingTenderLegAdded(TenderType.cash, amountMinor: 20000))
      ..add(const CheckoutStagingTenderLegAdded(TenderType.cash, amountMinor: 28000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('split-lock-and-pay-btn')));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }

    expect(find.byKey(const ValueKey<String>('receipt-marker')), findsOneWidget);
    final order = await h.db.select(h.db.orders).getSingle();
    expect(h.coordinator.lastOrderId, order.id);
    expect(h.coordinator.recordedHistory.single.orderId, order.id);
    expect(order.receiptNumber, '#${order.id}');
    expect(order.id, matches(RegExp(r'^\d{11}$')));
  });

  test('a self-checkout guest can never start a split payment', () {
    final coordinator = AppRouteCoordinator()..accessMode = AccessMode.selfCheckout;
    addTearDown(coordinator.dispose);
    coordinator.setPendingCart(_cartWithTotal(48000), TenderType.edcCard, isSplit: true);
    expect(coordinator.isSplitCheckout, isFalse);

    coordinator
      ..accessMode = AccessMode.cashierAdmin
      ..setPendingCart(_cartWithTotal(48000), TenderType.edcCard, isSplit: true);
    expect(coordinator.isSplitCheckout, isTrue);
  });

  testWidgets(
    'QRIS PaymentRouteHost stays in gateway error state with zero fallback QR when Mockoon is disconnected',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter(disconnected: true);
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        clock: FakeDualClock(),
      );
      final edc = SimulatedHalEdcAdapter(currency: idr, faultRegistry: FaultInjectionRegistry());

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.qris);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(
        MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(PosQrCanvas), findsNothing);
      expect(find.byKey(const ValueKey<String>('qris-awaiting-gateway')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('qris-gateway-error-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);
      expect(h.coordinator.recordedHistory, isEmpty);
      await _leavePayment(tester);
    },
  );

  testWidgets(
    'EDC PaymentRouteHost streams SimulatedHalEdcAdapter phases and settles with real approval metadata',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        clock: FakeDualClock(),
      );
      final edc = SimulatedHalEdcAdapter(
        currency: idr,
        faultRegistry: FaultInjectionRegistry(),
        stepDelay: const Duration(milliseconds: 100),
      );

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.edcCard);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(
        MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
      );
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
      expect(h.coordinator.recordedHistory.first.authCode, 'apx-000001');
      expect(h.coordinator.recordedHistory.first.rrn, '000001');
      expect(h.coordinator.recordedHistory.first.maskedPan, contains('1114'));
    },
  );

  for (final tender in <TenderType>[
    TenderType.edcCard,
    TenderType.qris,
    TenderType.virtualAccount,
  ]) {
    testWidgets('a ${tender.name} payment is in the database before the charge starts', (
      tester,
    ) async {
      final edc = _ManualEdc();
      final mockoon = _StatefulMockoonHttpAdapter();
      final h = await buildHarness(gateway: _mockGateway(mockoon), edcDriver: edc, tender: tender);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });
      Future<List<PaymentLeg>>? legsAtCharge;
      void probe() => legsAtCharge ??= h.sl<WalRepositoryPort>().getUnresolvedLegs();
      edc.onCharge = probe;
      mockoon.onCharge = probe;

      await tester.pumpWidget(
        MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      final leg = (await legsAtCharge!).single;
      expect(leg.tenderType, tender);
      expect(leg.amountMinor, const Money(48000, idr));
      expect(leg.fsmState, PaymentLegState.inFlight);
      final order = await h.sl<WalRepositoryPort>().getOrderById(leg.orderId);
      expect(order?.status, OrderStatus.locked);
      await _leavePayment(tester);
    });
  }

  testWidgets('leaving an unpaid QR cancels it, and the next order gets a new number', (
    tester,
  ) async {
    final mockoon = _StatefulMockoonHttpAdapter();
    final h = await buildHarness(
      gateway: _mockGateway(mockoon),
      edcDriver: _ManualEdc(),
      tender: TenderType.qris,
    );
    addTearDown(() async {
      h.router.dispose();
      await h.db.close();
    });
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final wal = h.sl<WalRepositoryPort>();
    final unpaid = (await wal.getUnresolvedLegs()).single;
    expect(unpaid.gatewayIntentId, 'qris-mock-1');
    h.router.go(Routes.register);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(mockoon.cancelledCodes, <String>['qris-mock-1']);
    expect(await wal.getUnresolvedLegs(), isEmpty);
    expect((await wal.getOrderById(unpaid.orderId))?.status, OrderStatus.cancelled);

    h.coordinator.orderCounter = 1;
    await h.coordinator.recordAndPersistPayment(
      walRepository: wal,
      clock: h.sl<DualClock>(),
      amountMinor: 48000,
      tenderType: TenderType.cash,
      cashTenderedMinor: 50000,
    );
    expect(h.coordinator.lastOrderId, isNot(unpaid.orderId));
    expect((await wal.getOrderById(h.coordinator.lastOrderId!))?.status, OrderStatus.paid);
  });

  testWidgets('a cancelled QR returns to the register only once the bank confirms', (tester) async {
    final mockoon = _StatefulMockoonHttpAdapter();
    final h = await buildHarness(
      gateway: _mockGateway(mockoon),
      edcDriver: _ManualEdc(),
      tender: TenderType.qris,
    );
    addTearDown(() async {
      h.router.dispose();
      await h.db.close();
    });
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    mockoon.disconnected = true;
    await tester.tap(find.byKey(const ValueKey<String>('qris-cancel-btn')));
    await tester.pumpAndSettle();
    expect(find.text('REGISTER'), findsNothing);
    expect(find.byKey(const ValueKey<String>('qris-cancel-unconfirmed-banner')), findsOneWidget);

    mockoon.disconnected = false;
    await tester.tap(find.byKey(const ValueKey<String>('qris-cancel-retry-btn')));
    await tester.pumpAndSettle();
    expect(find.text('REGISTER'), findsOneWidget);
    expect(mockoon.cancelledCodes, <String>['qris-mock-1']);
  });

  testWidgets('a cancelled card payment returns to the register only once confirmed', (
    tester,
  ) async {
    final edc = _ManualEdc();
    final h = await buildHarness(
      gateway: _UnusedGateway(),
      edcDriver: edc,
      tender: TenderType.edcCard,
    );
    addTearDown(() async {
      h.router.dispose();
      await h.db.close();
    });
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('edc-cancel-btn')));
    await tester.pump();
    await tester.pump(Motion.surfaceEnter);
    expect(edc.cancelCount, 1);
    expect(find.text('Cancelling Payment'), findsOneWidget);
    expect(find.text('REGISTER'), findsNothing);

    edc.frames.add(
      const EdcFrame(phase: EdcTerminalPhase.declined, sanitizedMessage: 'Sale cancelled'),
    );
    await tester.pumpAndSettle();
    expect(find.text('REGISTER'), findsOneWidget);
    expect((await h.db.select(h.db.orders).getSingle()).status, OrderStatus.cancelled);
    final leg = await h.db.select(h.db.paymentLegs).getSingle();
    expect(leg.fsmState, PaymentLegState.failed);
    expect(await h.db.select(h.db.ledgerEntries).get(), isEmpty);
  });

  testWidgets('a card approved after the cancel is saved and sent to the supervisor', (
    tester,
  ) async {
    final edc = _ManualEdc();
    final h = await buildHarness(
      gateway: _UnusedGateway(),
      edcDriver: edc,
      tender: TenderType.edcCard,
    );
    addTearDown(() async {
      h.router.dispose();
      await h.db.close();
    });
    await tester.pumpWidget(
      MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey<String>('edc-cancel-btn')));
    await tester.pump();
    edc.frames.add(
      const EdcFrame(
        phase: EdcTerminalPhase.approved,
        sanitizedMessage: 'Approved',
        approvalCode: '667382',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Card Was Charged'), findsOneWidget);
    expect((await h.db.select(h.db.orders).getSingle()).status, OrderStatus.paid);

    final wal = h.sl<WalRepositoryPort>();
    final review = (await wal.getOpenExceptions()).single;
    expect(review.orderId, h.coordinator.lastOrderId);
    expect(review.amountMinor, const Money(48000, idr));
    expect(review.gatewayRef, '667382');

    await tester.tap(find.byKey(const ValueKey<String>('edc-leave-btn')));
    await tester.pumpAndSettle();
    expect(find.text('REGISTER'), findsOneWidget);

    final console = SupervisorConsoleBloc(walRepository: wal, reversals: OrderReversalDao(h.db));
    addTearDown(console.close);
    console.add(
      SupervisorConsoleExceptionResolved(
        exceptionId: review.id,
        supervisorId: 'op-test-01',
        resolvedAtServerMs: 1735000000000,
      ),
    );
    await tester.pumpAndSettle();
    expect(await wal.getOpenExceptions(), isEmpty);
    final saved = await h.db.select(h.db.exceptionEvents).getSingle();
    expect(saved.status, ExceptionStatus.refunded);
    expect(saved.resolvedBySupervisorId, 'op-test-01');
  });

  testWidgets(
    'EDC PaymentRouteHost surfaces disconnected fault and never settles locally when simulator is disconnected',
    (tester) async {
      final mockoon = _StatefulMockoonHttpAdapter();
      final dio = Dio(BaseOptions(baseUrl: 'http://mockoon.local'))..httpClientAdapter = mockoon;
      final gateway = CloudBffGatewayAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        clock: FakeDualClock(),
      );
      final edc = SimulatedHalEdcAdapter(currency: idr, faultRegistry: FaultInjectionRegistry())
        ..setDisconnected(disconnected: true);

      final h = await buildHarness(gateway: gateway, edcDriver: edc, tender: TenderType.edcCard);
      addTearDown(() async {
        h.router.dispose();
        await h.db.close();
      });

      await tester.pumpWidget(
        MaterialApp.router(builder: idrMoneyBuilder, theme: PosTheme.light, routerConfig: h.router),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(Motion.surfaceEnter);
      await tester.pump(Motion.surfaceEnter);

      expect(find.byKey(const ValueKey<String>('edc-fault-banner')), findsNothing);
      expect(find.text('Waiting for Card'), findsNothing);
      expect(find.text('EDC Terminal Attention Required'), findsOneWidget);
      expect(find.textContaining('disconnected'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('receipt-marker')), findsNothing);
      expect(h.coordinator.recordedHistory, isEmpty);
    },
  );
}
