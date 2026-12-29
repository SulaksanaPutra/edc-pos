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
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_policy.dart';
import 'package:pos/features/boot_shift/application/pin_lockout_tier.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_cubit.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pin_lockout_state.dart';
import 'package:pos/ports/wal_repository_port.dart';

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
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() async =>
      const <CatalogItemCategory>[];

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
  }) async {
    return const OfflineCapSnapshot(
      queuedCount: 0,
      cumulativeExposureMinor: 0,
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

  group('PinLockoutCubit ADR-0004 ladder', () {
    late _MutableFakeDualClock clock;
    late _FakeWalRepository wal;
    late PinLockoutCubit cubit;

    setUp(() {
      clock = _MutableFakeDualClock();
      wal = _FakeWalRepository();
      cubit = PinLockoutCubit(
        dualClock: clock,
        walRepository: wal,
        terminalId: terminalId,
        overrideSigningSecret: secret,
        autoStartTicker: false,
      );
    });

    tearDown(() => cubit.close());

    blocTest<PinLockoutCubit, PinLockoutState>(
      'failures 1-3 show inline warnings without locking keypad',
      build: () => cubit,
      act: (c) {
        c
          ..recordFailedAttempt()
          ..recordFailedAttempt()
          ..recordFailedAttempt();
      },
      verify: (c) {
        expect(c.state.consecutiveFailures, 3);
        expect(c.state.tier, PinLockoutTier.inlineWarning);
        expect(c.state.isKeypadLocked, isFalse);
        expect(c.state.inlineWarning, contains('1 attempt before 30s cooldown'));
      },
    );

    test('failure 4 enforces 30s monotonic cooldown immune to OS wall-clock jumps', () {
      for (var i = 0; i < 4; i++) {
        cubit.recordFailedAttempt();
      }
      expect(cubit.state.tier, PinLockoutTier.cooldown30s);
      expect(cubit.state.isKeypadLocked, isTrue);
      expect(cubit.state.remainingMs, 30000);

      // Jump wall-clock forward by 24 hours AND backward by 24 hours: monotonicMs unchanged!
      clock.serverSyncedMs += 86400000;
      cubit.refreshCountdown();
      expect(cubit.state.isKeypadLocked, isTrue);
      expect(cubit.state.remainingMs, 30000);

      clock.serverSyncedMs -= 172800000;
      cubit.refreshCountdown();
      expect(cubit.state.isKeypadLocked, isTrue);
      expect(cubit.state.remainingMs, 30000);

      // Advance monotonic clock by 29s -> still locked with 1000ms remaining
      clock.monotonicMs += 29000;
      cubit.refreshCountdown();
      expect(cubit.state.isKeypadLocked, isTrue);
      expect(cubit.state.remainingMs, 1000);

      // Advance final 1s -> cooldown expires cleanly
      clock.monotonicMs += 1000;
      cubit.refreshCountdown();
      expect(cubit.state.isKeypadLocked, isFalse);
      expect(cubit.state.tier, PinLockoutTier.unlocked);
      expect(cubit.state.remainingMs, 0);
    });

    test('failures 5-7 enforce 5m lockout and failure 8 enters permanent Hard Lockdown', () {
      for (var i = 0; i < 5; i++) {
        cubit.recordFailedAttempt();
      }
      expect(cubit.state.tier, PinLockoutTier.lockout5m);
      expect(cubit.state.remainingMs, 300000);

      cubit.recordFailedAttempt(); // 6
      expect(cubit.state.tier, PinLockoutTier.lockout5m);
      cubit.recordFailedAttempt(); // 7
      expect(cubit.state.tier, PinLockoutTier.lockout5m);

      cubit.recordFailedAttempt(); // 8 -> permanent Hard Lockdown
      expect(cubit.state.tier, PinLockoutTier.hardLockdown);
      expect(cubit.state.isHardLockdown, isTrue);
      expect(cubit.state.lockoutUntilMonotonicMs, isNull);

      // Advancing monotonic clock by 10 hours never expires Hard Lockdown
      clock.monotonicMs += 36000000;
      cubit.refreshCountdown();
      expect(cubit.state.isHardLockdown, isTrue);
      expect(cubit.state.isKeypadLocked, isTrue);
    });

    test(
      'valid signed Supervisor Override QR unlocks Hard Lockdown, writes WAL audit, and rejects replay',
      () async {
        for (var i = 0; i < 8; i++) {
          cubit.recordFailedAttempt();
        }
        expect(cubit.state.isHardLockdown, isTrue);

        // Tampered payload rejected
        final badResult = await cubit.submitSupervisorOverrideQr(
          'pos-override:v1:$terminalId:sup-01:nonce-1:1735000000000:${'0' * 64}',
        );
        expect(badResult, isFalse);
        expect(cubit.state.isHardLockdown, isTrue);
        expect(cubit.state.overrideError, contains('signature'));
        expect(wal.savedExceptions, isEmpty);

        // Valid signed payload accepted
        final signed = PinLockoutPolicy.buildSignedPayload(
          signingSecret: secret,
          terminalId: terminalId,
          supervisorId: 'sup-01',
          nonce: 'nonce-abc-1',
          issuedAtServerMs: clock.serverSyncedMs,
        );
        final ok = await cubit.submitSupervisorOverrideQr(signed);
        expect(ok, isTrue);
        expect(cubit.state.tier, PinLockoutTier.unlocked);
        expect(cubit.state.consecutiveFailures, 0);
        expect(cubit.state.lastClearedBySupervisorId, 'sup-01');
        expect(wal.savedExceptions, hasLength(1));
        expect(wal.savedExceptions.single.status, ExceptionStatus.resolved);
        expect(wal.savedExceptions.single.resolvedBySupervisorId, 'sup-01');
        expect(wal.savedExceptions.single.gatewayRef, 'SUPERVISOR_OVERRIDE_QR:nonce-abc-1');

        // Re-trigger Hard Lockdown and verify exact same nonce is rejected as replay
        for (var i = 0; i < 8; i++) {
          cubit.recordFailedAttempt();
        }
        expect(cubit.state.isHardLockdown, isTrue);

        final replay = await cubit.submitSupervisorOverrideQr(signed);
        expect(replay, isFalse);
        expect(cubit.state.isHardLockdown, isTrue);
        expect(cubit.state.overrideError, contains('replay'));
        expect(wal.savedExceptions, hasLength(1));
      },
    );
  });
}
