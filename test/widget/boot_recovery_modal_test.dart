import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/utils/date_time_formatter.dart';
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
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_result_state.dart';
import 'package:pos/features/boot_shift/presentation/widgets/boot_recovery_modal.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';
import 'support/text_contrast_guideline.dart';

final class _TestClock implements DualClock {
  int _mono = 500;
  @override
  int get monotonicMs => _mono;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  void advance(int ms) => _mono += ms;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _TestWal implements WalRepositoryPort {
  final List<PaymentLeg> unresolved = <PaymentLeg>[
    const PaymentLeg(
      id: 'leg-1',
      orderId: 'ord-1',
      legIndex: 0,
      idempotencyKey: 'idem-1',
      tenderType: TenderType.edcCard,
      amountMinor: Money(250000, idr),
      fsmState: PaymentLegState.inFlight,
      fsmRank: 10,
      serverEventSeq: 1,
      edcReference: 'EDC-7788',
      createdAtServerMs: 1735000000000,
      updatedAtServerMs: 1735000000000,
    ),
  ];
  @override
  Future<List<PaymentLeg>> getUnresolvedLegs() async => unresolved;
  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async {}
  @override
  Future<void> saveExceptionEvent(ExceptionEvent event) async {}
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
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}
  @override
  Future<void> saveEodReconciliation(EodReconciliation reconciliation) async {}

  @override
  Future<EodReconciliation?> getLatestEodReconciliation() async => null;
  @override
  Future<void> saveShiftSession(ShiftSession shift) async {}
}

final class _TestGateway implements PaymentGatewayPort {
  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async => const GatewayPaymentResult(state: PaymentLegState.reversed, serverEventSeq: 2);
  @override
  Future<GatewayPaymentResult> authorize(GatewayPaymentRequest request) =>
      throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> commitHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) => throw UnimplementedError();
  @override
  Future<AcquirerClearingSummary> fetchClearingSummary(String batchId) =>
      throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> hold(GatewayPaymentRequest request) => throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> refundPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required Money amountMinor,
    required String reasonCode,
  }) => throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> releaseHold({
    required String gatewayIntentId,
    required String idempotencyKey,
  }) => throw UnimplementedError();
  @override
  Future<GatewayPaymentResult> voidPayment({
    required String idempotencyKey,
    required String gatewayIntentId,
    required String reasonCode,
  }) => throw UnimplementedError();
}

void main() {
  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders 01C BootRecoveryModal cleanly with PopScope(canPop: false) and a11y at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final clock = _TestClock();
        final bloc = BootRecoveryBloc(
          walRepository: _TestWal(),
          paymentGateway: _TestGateway(),
          dualClock: clock,
          terminalId: 'POS-TERM-07',
          closeSplitPayment: (_) async => false,
          autoStartTicker: false,
        );
        addTearDown(bloc.close);
        bloc.add(const BootRecoveryWalScanned());
        await bloc.stream.firstWhere((state) => state.activeLeg != null);

        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: BlocProvider<BootRecoveryBloc>.value(
              value: bloc,
              child: Scaffold(
                body: Center(
                  child: BootRecoveryModal(
                    onAcknowledgeAndContinue: () {},
                    onRequestSupervisorBypass: (_) async => const SupervisorElevationResult(
                      supervisorId: 'sup-1',
                      supervisorName: 'Sari',
                      reasonCode: StructuredReasonCode.bootRecoveryDeferred,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Unresolved Payment Found'), findsOneWidget);
        expect(find.text(DateTimeFormatter.formatServerTimestamp(1735000000000)), findsOneWidget);
        expect(find.text('2024-12-24 00:26:40 UTC'), findsNothing);
        expect(find.text('EDC-7788'), findsOneWidget);
        expect(find.text('POS-TERM-07'), findsOneWidget);
        expect(
          find.byWidgetPredicate((widget) => widget is PopScope && !widget.canPop),
          findsWidgets,
        );

        final semantics = tester.ensureSemantics();
        try {
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(posTextContrastGuideline));
        } finally {
          semantics.dispose();
        }
      },
    );
  }
}
