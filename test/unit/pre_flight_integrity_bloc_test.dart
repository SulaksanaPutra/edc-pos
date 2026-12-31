import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/security/simulated_attestation_adapter.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/fault_injection_registry.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/bloc/pre_flight_integrity_bloc.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('PreFlightIntegrityBloc', () {
    Future<
      (
        PosDatabase db,
        WalDao wal,
        FakeDualClock clock,
        FaultInjectionRegistry registry,
        SimulatedAttestationAdapter attestation,
        SessionContext session,
        PreFlightIntegrityBloc bloc,
      )
    >
    buildHarness() async {
      final db = PosDatabase(NativeDatabase.memory());
      final wal = WalDao(db);
      await wal.insertTerminalConfigIfAbsent(
        const TerminalConfig(
          moneySettings: idrStoreMoney,
          terminalId: 'POS-TEST-01',
          storeName: 'Test Store',
          branchCode: 'TEST-01',
          registerLabel: 'Register 01',
          defaultFloatMinor: Money(1500000, idr),
          inventoryTrackingEnabled: true,
        ),
      );
      await wal.insertOperatorIfAbsent(
        const Operator(
          id: 'op-cashier-01',
          displayName: 'Test Cashier',
          shortName: 'Cashier',
          role: OperatorRole.staff,
          pinHash: 'sha256:test',
        ),
      );
      final clock = FakeDualClock();
      final registry = FaultInjectionRegistry();
      final attestation = SimulatedAttestationAdapter(faultRegistry: registry, clock: clock);
      final session = SessionContext(walRepository: wal);
      await session.hydrate();
      final bloc = PreFlightIntegrityBloc(
        attestationPort: attestation,
        clock: clock,
        walRepository: wal,
        sessionContext: session,
      );
      return (db, wal, clock, registry, attestation, session, bloc);
    }

    test('emits ready when all 4 core checks pass', () async {
      final (db, _, _, registry, attestation, _, bloc) = await buildHarness();
      addTearDown(() async {
        await bloc.close();
        await attestation.dispose();
        await registry.dispose();
        await db.close();
      });

      bloc.add(const PreFlightCheckRequested());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.overallStatus, PreFlightOverallStatus.ready);
      expect(bloc.state.canOpenShift, isTrue);
      expect(bloc.state.isZeroized, isFalse);
      for (final check in bloc.state.checks) {
        expect(check.status, IntegrityCheckStatus.passed);
      }
    });

    test('blocks on clock skew > 2.0s and clears after resync', () async {
      final (db, _, clock, registry, attestation, _, bloc) = await buildHarness();
      addTearDown(() async {
        await bloc.close();
        await attestation.dispose();
        await registry.dispose();
        await db.close();
      });

      clock.jumpWallClockMs(2500);
      bloc.add(const PreFlightCheckRequested());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.overallStatus, PreFlightOverallStatus.clockSkewBlocked);
      expect(bloc.state.isClockSkewBlocked, isTrue);
      expect(bloc.state.canOpenShift, isFalse);
      expect(
        bloc.state.checkById(IntegrityCheckId.serverClockSync)?.status,
        IntegrityCheckStatus.failed,
      );

      bloc.add(const PreFlightClockResyncRequested());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.overallStatus, PreFlightOverallStatus.ready);
      expect(bloc.state.canOpenShift, isTrue);
      expect(bloc.state.clockDriftMs, 0);
    });

    test('zeroizes session and locks down on fatal root/SIM compromise', () async {
      final (db, _, _, registry, attestation, session, bloc) = await buildHarness();
      addTearDown(() async {
        await bloc.close();
        await attestation.dispose();
        await registry.dispose();
        await db.close();
      });

      registry.arm(ChaosFaultId.rootedDeviceSimSwap);
      bloc.add(const PreFlightCheckRequested());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.overallStatus, PreFlightOverallStatus.fatalLockdown);
      expect(bloc.state.isFatalLockdown, isTrue);
      expect(bloc.state.isZeroized, isTrue);
      expect(bloc.state.canOpenShift, isFalse);
      expect(session.isZeroized, isTrue);
      expect(session.terminalConfig, isNull);
      expect(session.activeShift, isNull);
      expect(session.activeOperator, isNull);
    });

    test('emits walUnresolved when dangling payment leg exists', () async {
      final (db, wal, clock, registry, attestation, _, bloc) = await buildHarness();
      addTearDown(() async {
        await bloc.close();
        await attestation.dispose();
        await registry.dispose();
        await db.close();
      });

      final nowMs = clock.serverSyncedMs;
      await wal.saveShiftSession(
        ShiftSession(
          id: 'shift-01',
          terminalId: 'POS-TEST-01',
          batchNumber: 1,
          batchStatus: BatchStatus.open,
          ownerOperatorId: 'op-cashier-01',
          activeOperatorId: 'op-cashier-01',
          openingFloatMinor: const Money(1500000, idr),
          status: ShiftStatus.open,
          openedAtServerMs: nowMs,
          openedAtMonotonicMs: 0,
        ),
      );
      await wal.commitOrderAndLegs(
        order: Order(
          tax: idrTax,
          id: 'ord-dangling-01',
          receiptNumber: 'RCP-0001',
          shiftId: 'shift-01',
          operatorId: 'op-cashier-01',
          subtotalMinor: const Money(48000, idr),
          discountMode: DiscountMode.none,
          discountMinor: zeroIdr,
          netTaxableMinor: const Money(48000, idr),
          taxMinor: const Money(5280, idr),
          cashRoundingMinor: zeroIdr,
          mdrMinor: zeroIdr,
          totalMinor: const Money(53280, idr),
          refundableRemainingMinor: const Money(53280, idr),
          status: OrderStatus.locked,
          version: 1,
          createdAtServerMs: nowMs,
          updatedAtServerMs: nowMs,
        ),
        lineItems: const [],
        legs: <PaymentLeg>[
          PaymentLeg(
            id: 'leg-01',
            orderId: 'ord-dangling-01',
            legIndex: 0,
            idempotencyKey: 'idem-01',
            tenderType: TenderType.edcCard,
            amountMinor: const Money(53280, idr),
            fsmState: PaymentLegState.inFlight,
            fsmRank: PaymentLegState.inFlight.rank,
            serverEventSeq: 1,
            createdAtServerMs: nowMs,
            updatedAtServerMs: nowMs,
          ),
        ],
      );

      bloc.add(const PreFlightCheckRequested());
      await Future<void>.delayed(Duration.zero);

      expect(bloc.state.overallStatus, PreFlightOverallStatus.walUnresolved);
      expect(bloc.state.isWalUnresolved, isTrue);
      expect(bloc.state.unresolvedWalCount, 1);
      expect(bloc.state.canOpenShift, isFalse);
    });
  });
}
