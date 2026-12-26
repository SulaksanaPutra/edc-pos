import 'dart:async';

import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/time/dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/checkout_cart_snapshot.dart';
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
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_breakdown.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:aegistill_mpos/ports/connectivity_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeClock implements DualClock {
  @override
  int get monotonicMs => 5000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _FakeConnectivity implements ConnectivityPort {
  final StreamController<ConnectivityState> _ctrl = StreamController<ConnectivityState>.broadcast();
  ConnectivityState current = ConnectivityState.online;

  void setState(ConnectivityState next) {
    current = next;
    _ctrl.add(next);
  }

  @override
  Future<ConnectivityState> currentStatus() async => current;

  @override
  Stream<ConnectivityState> get statusStream => _ctrl.stream;

  Future<void> dispose() => _ctrl.close();
}

final class _FakeWal implements WalRepositoryPort {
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

CheckoutCartSnapshot _sampleSnapshot() {
  return const CheckoutCartSnapshot(
    pricing: OrderPricingBreakdown(
      subtotalMinor: 100000,
      discountMode: DiscountMode.none,
      discountMinor: 0,
      netTaxableMinor: 100000,
      taxMinor: 11000,
      preRoundingTotalMinor: 111000,
      cashRoundingMinor: 0,
      totalMinor: 111000,
      mdrMinor: 0,
      hasCashTender: false,
    ),
  );
}

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'supports Split Evenly, EDC offline guard leg removal, and WCAG at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final conn = _FakeConnectivity();
        var nextId = 1;
        final bloc =
            CheckoutStagingBloc(
              connectivityPort: conn,
              walRepository: _FakeWal(),
              clock: _FakeClock(),
              idGenerator: () => 'leg-${nextId++}',
            )..add(
              CheckoutStagingStarted(
                cartSnapshot: _sampleSnapshot(),
                shiftId: 'shift-1',
                operatorId: 'op-1',
                isEdcConnected: true,
              ),
            );
        addTearDown(() async {
          await bloc.close();
          await conn.dispose();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: AegisTheme.light,
            home: BlocProvider<CheckoutStagingBloc>.value(
              value: bloc,
              child: const Scaffold(body: Center(child: SplitTenderOrchestratorModal())),
            ),
          ),
        );
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
        await tester.pumpAndSettle();

        // Add Cash + EDC legs and Split Evenly
        await tester.tap(find.byKey(const ValueKey<String>('add-tender-cash')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('add-tender-edc')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey<String>('split-evenly-btn')));
        await tester.pumpAndSettle();

        expect(bloc.state.legs.length, 2);
        expect(bloc.state.remainingToAllocateMinor, 0);

        // Simulate EDC disconnect -> 02D guard appears and remove icon stays enabled
        bloc.add(const EdcConnectionStatusChanged(isConnected: false));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey<String>('split-edc-offline-guard')), findsOneWidget);

        final edcLeg = bloc.state.legs.last;
        final removeFinder = find.byKey(ValueKey<String>('remove-leg-${edcLeg.id}'));
        await tester.ensureVisible(removeFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeFinder);
        await tester.pumpAndSettle();
        expect(bloc.state.legs.length, 1);
        expect(find.byKey(const ValueKey<String>('split-edc-offline-guard')), findsNothing);

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
