import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/time/dual_clock.dart';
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
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_elevation_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/supervisor_refund_bounds_state.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'support/store_money_fixtures.dart';

final class _FakeClock implements DualClock {
  @override
  int monotonicMs = 50000;

  @override
  int serverSyncedMs = 1735000000000;

  @override
  int get clockDriftMs => 0;

  @override
  void syncServerTime(int serverEpochMs) => serverSyncedMs = serverEpochMs;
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
  final cashier = Operator(
    id: 'op-cashier',
    displayName: 'Siti Staff',
    shortName: 'Siti',
    role: OperatorRole.staff,
    pinHash: Sha256Hasher.digestHex('op-cashier:111111'),
  );
  final guest = Operator(
    id: 'op-guest',
    displayName: 'Guest User',
    shortName: 'Guest',
    role: OperatorRole.guest,
    pinHash: Sha256Hasher.digestHex('op-guest:222222'),
  );
  final supervisor = Operator(
    id: 'op-sup',
    displayName: 'Rina Supervisor',
    shortName: 'Rina',
    role: OperatorRole.supervisor,
    pinHash: Sha256Hasher.digestHex('op-sup:654321'),
  );

  group('SupervisorElevationBloc', () {
    late PinLockoutBloc lockout;
    late SupervisorElevationBloc bloc;

    setUp(() {
      lockout = PinLockoutBloc(
        currency: idr,
        dualClock: _FakeClock(),
        walRepository: _NoopWal(),
        terminalId: 'TERM-01',
        overrideSigningSecret: 'secret-v1',
        autoStartTicker: false,
      );
      bloc = SupervisorElevationBloc(
        operators: <Operator>[cashier, guest, supervisor],
        allowedReasonCodes: const <StructuredReasonCode>[
          StructuredReasonCode.defectiveProduct,
          StructuredReasonCode.duplicateCharge,
        ],
        lockoutBloc: lockout,
        refundBounds: const SupervisorRefundBounds(maxRefundableMinor: 100000),
        requiresVelocityReauth: true,
      );
    });

    tearDown(() async {
      await bloc.close();
      await lockout.close();
    });

    test(
      'enforces reason code, refund bounds, velocity re-auth, and role == supervisor only',
      () async {
        for (final d in '654321'.split('')) {
          bloc.add(SupervisorElevationPinDigitPressed(d));
        }
        bloc.add(const SupervisorElevationSubmitted());
        await pumpEventQueue();
        expect(bloc.state.authorizedResult, isNull);
        expect(bloc.state.errorMessage, const Notice(NoticeCode.reasonRequired));

        bloc
          ..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.defectiveProduct))
          ..add(const SupervisorElevationRefundAmountChanged(150000));
        await pumpEventQueue();
        expect(bloc.state.isRefundValid, isFalse);
        bloc.add(const SupervisorElevationSubmitted());
        await pumpEventQueue();
        expect(bloc.state.authorizedResult, isNull);

        bloc.add(const SupervisorElevationRefundAmountChanged(50000));
        await pumpEventQueue();
        expect(bloc.state.isRefundValid, isTrue);
        bloc.add(const SupervisorElevationSubmitted());
        await pumpEventQueue();
        expect(bloc.state.authorizedResult, isNull);
        expect(bloc.state.errorMessage, const Notice(NoticeCode.cardActivityCheckRequired));

        bloc
          ..add(const SupervisorElevationVelocityReauthChanged(confirmed: true))
          ..add(const SupervisorElevationPinCleared());
        for (final d in '111111'.split('')) {
          bloc.add(SupervisorElevationPinDigitPressed(d));
        }
        bloc.add(const SupervisorElevationSubmitted());
        await pumpEventQueue();
        expect(bloc.state.authorizedResult, isNull);
        expect(bloc.state.errorMessage, const Notice(NoticeCode.elevationRoleRequired));
        expect(lockout.state.consecutiveFailures, 1);

        for (final d in '222222'.split('')) {
          bloc.add(SupervisorElevationPinDigitPressed(d));
        }
        bloc.add(const SupervisorElevationSubmitted());
        await pumpEventQueue();
        expect(bloc.state.authorizedResult, isNull);
        expect(lockout.state.consecutiveFailures, 2);

        for (final d in '654321'.split('')) {
          bloc.add(SupervisorElevationPinDigitPressed(d));
        }
        bloc.add(const SupervisorElevationSubmitted());
        await pumpEventQueue();
        final result = bloc.state.authorizedResult;
        expect(result, isNotNull);
        expect(result!.supervisorId, 'op-sup');
        expect(result.reasonCode, StructuredReasonCode.defectiveProduct);
        expect(result.refundAmountMinor, 50000);
        expect(result.velocityReauthConfirmed, isTrue);
        expect(lockout.state.consecutiveFailures, 0);
      },
    );

    test('4 consecutive invalid PIN attempts escalate into 01D 30s cooldown', () async {
      bloc
        ..add(const SupervisorElevationReasonCodeSelected(StructuredReasonCode.duplicateCharge))
        ..add(const SupervisorElevationVelocityReauthChanged(confirmed: true));

      for (var attempt = 0; attempt < 4; attempt++) {
        for (final d in '999999'.split('')) {
          bloc.add(SupervisorElevationPinDigitPressed(d));
        }
        bloc.add(const SupervisorElevationSubmitted());
        await pumpEventQueue();
        expect(bloc.state.authorizedResult, isNull);
      }
      expect(lockout.state.tier, PinLockoutTier.cooldown30s);
      expect(lockout.state.isKeypadLocked, isTrue);
    });
  });
}
