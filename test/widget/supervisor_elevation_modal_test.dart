import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_pin_dots.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/eod_reconciliation.dart';
import 'package:aegistill_mpos/domain/entities/exception_event.dart';
import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/offline_queue_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/refund_record.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/structured_reason_code.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_elevation_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/supervisor_elevation_modal.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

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
    required List<LedgerEntry> ledgerEntries,
  }) async {}
  @override
  Future<void> checkpointWalTruncate() async {}
  @override
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) async {}
  @override
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}
  @override
  Future<List<CatalogItem>> getActiveCatalogItems() async => const <CatalogItem>[];
  @override
  Future<List<Operator>> getActiveOperators() async => const <Operator>[];
  @override
  Future<ShiftSession?> getActiveShift() async => null;
  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];
  @override
  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId) async => const <LedgerEntry>[];
  @override
  Future<List<PaymentLeg>> getLegsForOrder(String orderId) async => const <PaymentLeg>[];
  @override
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) async =>
      const OfflineCapSnapshot(queuedCount: 0, cumulativeExposureMinor: 0, cardAttemptsLastHour: 0);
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
    required PinLockoutCubit lockout,
    required SupervisorElevationCubit cubit,
    VoidCallback? onAuthorized,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: AegisTheme.light,
        home: MultiBlocProvider(
          providers: <BlocProvider<dynamic>>[
            BlocProvider<PinLockoutCubit>.value(value: lockout),
            BlocProvider<SupervisorElevationCubit>.value(value: cubit),
          ],
          child: Scaffold(
            body: Center(
              child: SingleChildScrollView(
                child: SupervisorElevationModal(
                  title: 'Authorize Refund',
                  actionSummary: 'Supervisor approval required for refund on #ORD-0042.',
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
      final lockout = PinLockoutCubit(
        dualClock: _FakeClock(),
        walRepository: _NoopWal(),
        terminalId: 'TERM-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      final cubit = SupervisorElevationCubit(
        operators: <Operator>[supervisor],
        allowedReasonCodes: const <StructuredReasonCode>[
          StructuredReasonCode.defectiveProduct,
          StructuredReasonCode.customerCancellation,
        ],
        lockoutCubit: lockout,
        refundBounds: const SupervisorRefundBounds(maxRefundableMinor: 75000),
        requiresVelocityReauth: true,
      );
      addTearDown(() async {
        await cubit.close();
        await lockout.close();
      });

      await pumpModal(tester, viewport: const Size(1180, 820), lockout: lockout, cubit: cubit);
      expect(find.text('Authorize Refund'), findsOneWidget);
      expect(find.text('Defective Product'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('velocity-reauth-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-refund-input')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')), findsOneWidget);
      expect(find.byType(AegisPinDots), findsNothing);

      final field = tester.widget<TextField>(
        find.byKey(const ValueKey<String>('supervisor-refund-input')),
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
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets(
      'formats refund IDR live via currency keypad and runs 2-step flow preserving inputs on Back',
      (tester) async {
        var authorizedCount = 0;
        final lockout = PinLockoutCubit(
          dualClock: _FakeClock(),
          walRepository: _NoopWal(),
          terminalId: 'TERM-01',
          overrideSigningSecret: 'secret-v1',
          autoStartTicker: false,
        );
        final cubit = SupervisorElevationCubit(
          operators: <Operator>[supervisor],
          allowedReasonCodes: const <StructuredReasonCode>[
            StructuredReasonCode.defectiveProduct,
            StructuredReasonCode.customerCancellation,
          ],
          lockoutCubit: lockout,
          refundBounds: const SupervisorRefundBounds(maxRefundableMinor: 100000),
          requiresVelocityReauth: true,
        );
        addTearDown(() async {
          await cubit.close();
          await lockout.close();
        });

        await pumpModal(
          tester,
          viewport: const Size(1180, 820),
          lockout: lockout,
          cubit: cubit,
          onAuthorized: () => authorizedCount++,
        );

        TextField refundField() => tester.widget<TextField>(
          find.byKey(const ValueKey<String>('supervisor-refund-input')),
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
        expect(cubit.state.refundAmountMinor, 50000);

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')));
        await tester.pump();
        expect(find.byType(AegisPinDots), findsNothing);

        await tester.tap(find.byKey(const ValueKey<String>('reason-chip-DEFECTIVE_PRODUCT')));
        await tester.tap(find.byKey(const ValueKey<String>('velocity-reauth-checkbox')));
        await tester.pump();

        await tester.ensureVisible(
          find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')));
        await tester.pumpAndSettle();
        expect(find.byType(AegisPinDots), findsOneWidget);
        expect(find.byKey(const ValueKey<String>('supervisor-refund-input')), findsNothing);
        expect(find.byKey(const ValueKey<String>('supervisor-pin-summary')), findsOneWidget);
        expect(find.text('Defective Product'), findsOneWidget);
        expect(find.text('Rp 50.000'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey<String>('supervisor-back-btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('supervisor-refund-input')), findsOneWidget);
        expect(refundField().controller?.text, '50.000');
        expect(cubit.state.selectedReasonCode, StructuredReasonCode.defectiveProduct);
        expect(cubit.state.velocityReauthConfirmed, isTrue);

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
      final lockout = PinLockoutCubit(
        dualClock: _FakeClock(),
        walRepository: _NoopWal(),
        terminalId: 'TERM-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      final cubit = SupervisorElevationCubit(
        operators: <Operator>[supervisor],
        allowedReasonCodes: const <StructuredReasonCode>[
          StructuredReasonCode.defectiveProduct,
          StructuredReasonCode.customerCancellation,
        ],
        lockoutCubit: lockout,
        refundBounds: const SupervisorRefundBounds(maxRefundableMinor: 100000),
        requiresVelocityReauth: true,
      );
      addTearDown(() async {
        await cubit.close();
        await lockout.close();
      });

      await pumpModal(tester, viewport: const Size(390, 844), lockout: lockout, cubit: cubit);
      expect(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('reason-chip-DEFECTIVE_PRODUCT')));
      await tester.tap(find.byKey(const ValueKey<String>('velocity-reauth-checkbox')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey<String>('supervisor-continue-pin-btn')));
      await tester.pumpAndSettle();
      expect(find.byType(AegisPinDots), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-back-btn')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('supervisor-authorize-btn')), findsOneWidget);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('renders cleanly at 390x844 and switches to 01D lockout card when locked', (
      tester,
    ) async {
      final lockout = PinLockoutCubit(
        dualClock: _FakeClock(),
        walRepository: _NoopWal(),
        terminalId: 'TERM-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      final cubit = SupervisorElevationCubit(
        operators: <Operator>[supervisor],
        allowedReasonCodes: const <StructuredReasonCode>[StructuredReasonCode.eodVarianceApproved],
        lockoutCubit: lockout,
      );
      addTearDown(() async {
        await cubit.close();
        await lockout.close();
      });

      for (var i = 0; i < 4; i++) {
        lockout.recordFailedAttempt();
      }

      await pumpModal(tester, viewport: const Size(390, 844), lockout: lockout, cubit: cubit);
      expect(find.byKey(const ValueKey<String>('terminal-lockout-card')), findsOneWidget);
      expect(find.text('00:30'), findsOneWidget);

      final semantics = tester.ensureSemantics();
      try {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    });
  });
}
