import 'package:bloc_test/bloc_test.dart';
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
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_policy.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_bloc.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'support/store_money_fixtures.dart';

final class _MutableFakeDualClock implements DualClock {
  _MutableFakeDualClock();

  @override
  int monotonicMs = 100000;

  @override
  int serverSyncedMs = 1735000000000;

  @override
  int get clockDriftMs => 0;

  @override
  void syncServerTime(int serverEpochMs) {
    serverSyncedMs = serverEpochMs;
  }
}

final class _FakeWalRepository implements WalRepositoryPort {
  final List<ExceptionEvent> savedExceptions = <ExceptionEvent>[];

  @override
  Future<void> saveExceptionEvent(ExceptionEvent event) async {
    savedExceptions.add(event);
  }

  @override
  Future<List<ExceptionEvent>> getOpenExceptions() async => savedExceptions;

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
  }) async {
    return const OfflineCapSnapshot(
      queuedCount: 0,
      cumulativeExposureMinor: zeroIdr,
      cardAttemptsLastHour: 0,
    );
  }

  @override
  Future<List<OfflineQueueItem>> getOfflineQueue() async => const <OfflineQueueItem>[];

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
  Future<void> saveShiftSession(ShiftSession shift) async {}

  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async {}

  @override
  Future<void> enqueueOfflineItem(OfflineQueueItem item) async {}
}

void main() {
  const secret = 'test-supervisor-override-secret-v1';
  const terminalId = 'TERM-JKT-01';

  group('PinLockoutBloc ADR-0004 ladder', () {
    late _MutableFakeDualClock clock;
    late _FakeWalRepository wal;
    late PinLockoutBloc bloc;

    setUp(() {
      clock = _MutableFakeDualClock();
      wal = _FakeWalRepository();
      bloc = PinLockoutBloc(
        currency: idr,
        dualClock: clock,
        walRepository: wal,
        terminalId: terminalId,
        overrideSigningSecret: secret,
        autoStartTicker: false,
      );
    });

    tearDown(() => bloc.close());

    blocTest<PinLockoutBloc, PinLockoutState>(
      'failures 1-3 show inline warnings without locking keypad',
      build: () => bloc,
      act: (b) {
        b
          ..add(const PinLockoutFailedAttemptRecorded())
          ..add(const PinLockoutFailedAttemptRecorded())
          ..add(const PinLockoutFailedAttemptRecorded());
      },
      verify: (b) {
        expect(b.state.consecutiveFailures, 3);
        expect(b.state.tier, PinLockoutTier.inlineWarning);
        expect(b.state.isKeypadLocked, isFalse);
        expect(b.state.inlineWarning, const Notice(NoticeCode.pinIncorrect, count: 1, name: '3/8'));
      },
    );

    test('refuses every override QR when no signing secret is provisioned', () async {
      final unprovisioned = PinLockoutBloc(
        currency: idr,
        dualClock: clock,
        walRepository: wal,
        terminalId: terminalId,
        autoStartTicker: false,
      );
      addTearDown(unprovisioned.close);
      for (var i = 0; i < 4; i++) {
        unprovisioned.add(const PinLockoutFailedAttemptRecorded());
      }
      unprovisioned.add(const PinLockoutSupervisorOverrideQrSubmitted('any-code'));
      await pumpEventQueue();

      expect(unprovisioned.state.isKeypadLocked, isTrue);
      expect(unprovisioned.state.overrideError, const Notice(NoticeCode.overrideNotSetUp));
    });

    test('failure 4 enforces 30s monotonic cooldown immune to OS wall-clock jumps', () async {
      for (var i = 0; i < 4; i++) {
        bloc.add(const PinLockoutFailedAttemptRecorded());
      }
      await pumpEventQueue();
      expect(bloc.state.tier, PinLockoutTier.cooldown30s);
      expect(bloc.state.isKeypadLocked, isTrue);
      expect(bloc.state.remainingMs, 30000);

      clock.serverSyncedMs += 86400000;
      bloc.add(const PinLockoutCountdownRefreshed());
      await pumpEventQueue();
      expect(bloc.state.isKeypadLocked, isTrue);
      expect(bloc.state.remainingMs, 30000);

      clock.serverSyncedMs -= 172800000;
      bloc.add(const PinLockoutCountdownRefreshed());
      await pumpEventQueue();
      expect(bloc.state.isKeypadLocked, isTrue);
      expect(bloc.state.remainingMs, 30000);

      clock.monotonicMs += 29000;
      bloc.add(const PinLockoutCountdownRefreshed());
      await pumpEventQueue();
      expect(bloc.state.isKeypadLocked, isTrue);
      expect(bloc.state.remainingMs, 1000);

      clock.monotonicMs += 1000;
      bloc.add(const PinLockoutCountdownRefreshed());
      await pumpEventQueue();
      expect(bloc.state.isKeypadLocked, isFalse);
      expect(bloc.state.tier, PinLockoutTier.unlocked);
      expect(bloc.state.remainingMs, 0);
    });

    test('failures 5-7 enforce 5m lockout and failure 8 enters permanent Hard Lockdown', () async {
      for (var i = 0; i < 5; i++) {
        bloc.add(const PinLockoutFailedAttemptRecorded());
      }
      await pumpEventQueue();
      expect(bloc.state.tier, PinLockoutTier.lockout5m);
      expect(bloc.state.remainingMs, 300000);

      bloc.add(const PinLockoutFailedAttemptRecorded());
      await pumpEventQueue();
      expect(bloc.state.tier, PinLockoutTier.lockout5m);
      bloc.add(const PinLockoutFailedAttemptRecorded());
      await pumpEventQueue();
      expect(bloc.state.tier, PinLockoutTier.lockout5m);

      bloc.add(const PinLockoutFailedAttemptRecorded());
      await pumpEventQueue();
      expect(bloc.state.tier, PinLockoutTier.hardLockdown);
      expect(bloc.state.isHardLockdown, isTrue);
      expect(bloc.state.lockoutUntilMonotonicMs, isNull);

      clock.monotonicMs += 36000000;
      bloc.add(const PinLockoutCountdownRefreshed());
      await pumpEventQueue();
      expect(bloc.state.isHardLockdown, isTrue);
      expect(bloc.state.isKeypadLocked, isTrue);
    });

    test(
      'valid signed Supervisor Override QR unlocks Hard Lockdown, writes WAL audit, and rejects replay',
      () async {
        for (var i = 0; i < 8; i++) {
          bloc.add(const PinLockoutFailedAttemptRecorded());
        }
        await pumpEventQueue();
        expect(bloc.state.isHardLockdown, isTrue);

        bloc.add(
          PinLockoutSupervisorOverrideQrSubmitted(
            'pos-override:v1:$terminalId:sup-01:nonce-1:1735000000000:${'0' * 64}',
          ),
        );
        await pumpEventQueue();
        expect(bloc.state.isHardLockdown, isTrue);
        expect(bloc.state.overrideError, const Notice(NoticeCode.overrideRejected));
        expect(wal.savedExceptions, isEmpty);

        final signed = PinLockoutPolicy.buildSignedPayload(
          signingSecret: secret,
          terminalId: terminalId,
          supervisorId: 'sup-01',
          nonce: 'nonce-abc-1',
          issuedAtServerMs: clock.serverSyncedMs,
        );
        bloc.add(PinLockoutSupervisorOverrideQrSubmitted(signed));
        await pumpEventQueue();
        expect(bloc.state.tier, PinLockoutTier.unlocked);
        expect(bloc.state.consecutiveFailures, 0);
        expect(bloc.state.lastClearedBySupervisorId, 'sup-01');
        expect(wal.savedExceptions, hasLength(1));
        expect(wal.savedExceptions.single.status, ExceptionStatus.resolved);
        expect(wal.savedExceptions.single.resolvedBySupervisorId, 'sup-01');
        expect(wal.savedExceptions.single.gatewayRef, 'SUPERVISOR_OVERRIDE_QR:nonce-abc-1');

        for (var i = 0; i < 8; i++) {
          bloc.add(const PinLockoutFailedAttemptRecorded());
        }
        await pumpEventQueue();
        expect(bloc.state.isHardLockdown, isTrue);

        bloc.add(PinLockoutSupervisorOverrideQrSubmitted(signed));
        await pumpEventQueue();
        expect(bloc.state.isHardLockdown, isTrue);
        expect(bloc.state.overrideError, const Notice(NoticeCode.overrideAlreadyUsed));
        expect(wal.savedExceptions, hasLength(1));
      },
    );
  });
}
