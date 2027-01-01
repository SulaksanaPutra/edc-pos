import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_pin_dots.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/order_void.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _FakeClock implements DualClock {
  @override
  int get monotonicMs => 10000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _NoopWal implements WalRepositoryPort {
  @override
  Future<void> appendLedgerBatch(List<LedgerEntry> entries) async {}
  @override
  Future<void> applyRefundWithOcc({
    required RefundRecord refund,
    required int expectedVersion,
  }) async {}

  @override
  Future<void> commitReversalRequest({
    required ExceptionEvent request,
    required int expectedVersion,
  }) async {}

  @override
  Future<void> applyVoidWithOcc({
    required OrderVoid orderVoid,
    required int expectedVersion,
  }) async {}
  @override
  Future<void> checkpointWalTruncate() async {}
  @override
  Future<void> markOrderPaid(Order order) async {}

  @override
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) async {}
  @override
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}
  @override
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() async =>
      const <CatalogItemCategory>[];

  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[];
  @override
  Future<List<Operator>> getActiveOperators() async => const <Operator>[];
  @override
  Future<int> getNextBatchNumber() async => 1;

  @override
  Future<ShiftSession?> getActiveShift() async => null;
  @override
  Future<void> cancelLockedOrder(Order order) async {}

  @override
  Future<List<String>> getOpenSplitOrderIds() async => const <String>[];

  @override
  Future<List<Order>> getCompletedOrders(String shiftId) async => const <Order>[];

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];
  @override
  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId) async => const <LedgerEntry>[];
  @override
  Future<List<PaymentLeg>> getPaidLegsInBatch(int batchNumber) async => const <PaymentLeg>[];

  @override
  Future<void> settleShift({
    required ShiftSession shift,
    required EodReconciliation reconciliation,
  }) async {}

  @override
  Future<List<PaymentLeg>> getLegsForOrder(String orderId) async => const <PaymentLeg>[];
  @override
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) async => const OfflineCapSnapshot(
    queuedCount: 0,
    cumulativeExposureMinor: zeroIdr,
    cardAttemptsLastHour: 0,
  );
  @override
  Future<List<OfflineQueueItem>> getOfflineQueue() async => const <OfflineQueueItem>[];
  @override
  Future<List<ExceptionEvent>> getOpenExceptions() async => const <ExceptionEvent>[];
  @override
  Future<Order?> getOrderById(String orderId) async => null;
  @override
  Future<TerminalConfig?> getTerminalConfig() async => null;
  @override
  Future<List<PaymentLeg>> getUnresolvedLegs() async => const <PaymentLeg>[];
  @override
  Future<void> saveEodReconciliation(EodReconciliation reconciliation) async {}

  @override
  Future<EodReconciliation?> getLatestEodReconciliation() async => null;
  @override
  Future<void> saveExceptionEvent(ExceptionEvent event) async {}
  @override
  Future<void> saveShiftSession(ShiftSession shift) async {}
  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async {}
}

void main() {
  final supervisor = Operator(
    id: 'op-sup',
    displayName: 'Rina Supervisor',
    shortName: 'Rina',
    role: OperatorRole.supervisor,
    pinHash: Sha256Hasher.digestHex('op-sup:654321'),
  );

  Future<void> pumpModal(
    WidgetTester tester, {
    required Size viewport,
    required PinLockoutBloc lockout,
    required SupervisorElevationBloc bloc,
    VoidCallback? onAuthorized,
  }) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<PinLockoutBloc>.value(value: lockout),
            BlocProvider<SupervisorElevationBloc>.value(value: bloc),
          ],
          child: Scaffold(
            body: Center(
              child: SingleChildScrollView(
                child: SupervisorElevationModal(
                  title: 'Authorize Refund',
                  actionSummary: 'Supervisor approval required for refund on #20261201042.',
                  terminalId: 'TERM-01',
                  onScanSupervisorOverrideQr: () {},
                  onAuthorized: onAuthorized,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('SupervisorElevationModal', () {
    testWidgets('renders cleanly at 1180x820 and passes AccessibilityGuidelines', (tester) async {
      final lockout = PinLockoutBloc(
        currency: idr,
        dualClock: _FakeClock(),
        walRepository: _NoopWal(),
        terminalId: 'TERM-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      final bloc = SupervisorElevationBloc(
        operators: <Operator>[supervisor],
        allowedReasonCodes: const <StructuredReasonCode>[
          StructuredReasonCode.defectiveProduct,
          StructuredReasonCode.customerCancellation,
        ],
        lockoutBloc: lockout,
        refundBounds: const SupervisorRefundBounds(maxRefundableMinor: 75000),
        requiresVelocityReauth: true,
      );
      addTearDown(() async {
        await bloc.close();
        await lockout.close();
      });

      await pumpModal(tester, viewport: const Size(1180, 820), lockout: lockout, bloc: bloc);
      expect(find.text('Authorize Refund'), findsOneWidget);
      expect(find.text('Defective Product'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('velocity-reauth-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-refund-input')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')), findsOneWidget);
      expect(find.byType(PosPinDots), findsNothing);

      final field = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const ValueKey<String>('supervisor-refund-input')),
          matching: find.byType(TextField),
        ),
      );
      expect(field.readOnly, isTrue);
      expect(field.keyboardType, TextInputType.none);
      expect(field.enableInteractiveSelection, isFalse);
      expect(field.showCursor, isFalse);
      expect(field.decoration?.prefixText, 'Rp ');
      expect(field.controller?.text, '75.000');

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(posTextContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets(
      'formats refund IDR live via currency keypad and runs 2-step flow preserving inputs on Back',
      (tester) async {
        var authorizedCount = 0;
        final lockout = PinLockoutBloc(
          currency: idr,
          dualClock: _FakeClock(),
          walRepository: _NoopWal(),
          terminalId: 'TERM-01',
          overrideSigningSecret: 'secret-v1',
          autoStartTicker: false,
        );
        final bloc = SupervisorElevationBloc(
          operators: <Operator>[supervisor],
          allowedReasonCodes: const <StructuredReasonCode>[
            StructuredReasonCode.defectiveProduct,
            StructuredReasonCode.customerCancellation,
          ],
          lockoutBloc: lockout,
          refundBounds: const SupervisorRefundBounds(maxRefundableMinor: 100000),
          requiresVelocityReauth: true,
        );
        addTearDown(() async {
          await bloc.close();
          await lockout.close();
        });

        await pumpModal(
          tester,
          viewport: const Size(1180, 820),
          lockout: lockout,
          bloc: bloc,
          onAuthorized: () => authorizedCount++,
        );

        TextField refundField() => tester.widget<TextField>(
          find.descendant(
            of: find.byKey(const ValueKey<String>('supervisor-refund-input')),
            matching: find.byType(TextField),
          ),
        );

        expect(refundField().controller?.text, '100.000');

        for (var i = 0; i < 6; i++) {
          await tester.tap(find.byKey(const ValueKey<String>('keypad-backspace')));
        }
        await tester.pump();
        expect(refundField().controller?.text, isEmpty);

        await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-5')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad-digit-0')));
        await tester.tap(find.byKey(const ValueKey<String>('keypad-triple-zero')));
        await tester.pump();
        expect(refundField().controller?.text, '50.000');
        expect(bloc.state.refundAmountMinor, 50000);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')));
        await tester.pump();
        expect(find.byType(PosPinDots), findsNothing);

        await tester.tap(find.byKey(const ValueKey<String>('reason-chip-DEFECTIVE_PRODUCT')));
        await tester.tap(find.byKey(const ValueKey<String>('velocity-reauth-checkbox')));
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')));
        await tester.pumpAndSettle();
        expect(find.byType(PosPinDots), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('supervisor-refund-input')), findsNothing);
        expect(find.byKey(const ValueKey<String>('supervisor-pin-summary')), findsOneWidget);
        expect(find.text('Defective Product'), findsOneWidget);
        expect(find.text('Rp 50.000'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('supervisor-back-btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('supervisor-refund-input')), findsOneWidget);
        expect(refundField().controller?.text, '50.000');
        expect(bloc.state.selectedReasonCode, StructuredReasonCode.defectiveProduct);
        expect(bloc.state.velocityReauthConfirmed, isTrue);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')));
        await tester.pumpAndSettle();
        for (final d in '654321'.split('')) {
          await tester.tap(find.byKey(ValueKey<String>('keypad-digit-$d')));
        }
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey<String>('supervisor-authorize-btn')));
        await tester.pumpAndSettle();
        expect(authorizedCount, 1);
      },
    );

    testWidgets('both steps render cleanly at 390x844 without overflow', (tester) async {
      final lockout = PinLockoutBloc(
        currency: idr,
        dualClock: _FakeClock(),
        walRepository: _NoopWal(),
        terminalId: 'TERM-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      final bloc = SupervisorElevationBloc(
        operators: <Operator>[supervisor],
        allowedReasonCodes: const <StructuredReasonCode>[
          StructuredReasonCode.defectiveProduct,
          StructuredReasonCode.customerCancellation,
        ],
        lockoutBloc: lockout,
        refundBounds: const SupervisorRefundBounds(maxRefundableMinor: 100000),
        requiresVelocityReauth: true,
      );
      addTearDown(() async {
        await bloc.close();
        await lockout.close();
      });

      await pumpModal(tester, viewport: const Size(390, 844), lockout: lockout, bloc: bloc);
      expect(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('reason-chip-DEFECTIVE_PRODUCT')));
      await tester.tap(find.byKey(const ValueKey<String>('velocity-reauth-checkbox')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(PosPinDots), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-back-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-authorize-btn')), findsOneWidget);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(posTextContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('renders cleanly at 390x844 and switches to 01D lockout card when locked', (
      tester,
    ) async {
      final lockout = PinLockoutBloc(
        currency: idr,
        dualClock: _FakeClock(),
        walRepository: _NoopWal(),
        terminalId: 'TERM-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      final bloc = SupervisorElevationBloc(
        operators: <Operator>[supervisor],
        allowedReasonCodes: const <StructuredReasonCode>[StructuredReasonCode.eodVarianceApproved],
        lockoutBloc: lockout,
      );
      addTearDown(() async {
        await bloc.close();
        await lockout.close();
      });

      for (var i = 0; i < 4; i++) {
        lockout.add(const PinLockoutFailedAttemptRecorded());
      }
      await tester.runAsync(() => lockout.stream.firstWhere((state) => state.isKeypadLocked));

      await pumpModal(tester, viewport: const Size(390, 844), lockout: lockout, bloc: bloc);
      expect(find.byKey(const ValueKey<String>('terminal-lockout-card')), findsOneWidget);
      expect(find.text('00:30'), findsOneWidget);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(posTextContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });
  });
}
