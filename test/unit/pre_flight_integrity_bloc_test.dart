import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/wal_repository_adapter.dart';
import 'package:aegistill_mpos/adapters/security/simulated_attestation_adapter.dart';
import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/core/utils/fault_injection_registry.dart';
import 'package:aegistill_mpos/core/utils/session_context.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/pre_flight_integrity_bloc.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PreFlightIntegrityBloc', () {
    Future<
      (
        AegisDatabase db,
        WalRepositoryImpl wal,
        FakeDualClock clock,
        FaultInjectionRegistry registry,
        SimulatedAttestationAdapter attestation,
        SessionContext session,
        PreFlightIntegrityBloc bloc,
      )
    >
    buildHarness() async {
      final db = AegisDatabase(NativeDatabase.memory());
      final wal = WalRepositoryImpl(db);
      await wal.dao.insertTerminalConfigIfAbsent(
        const TerminalConfig(
          terminalId: 'POS-TEST-01',
          storeName: 'Test Store',
          branchCode: 'TEST-01',
          registerLabel: 'Register 01',
          defaultFloatMinor: 1500000,
          inventoryTrackingEnabled: true,
        ),
      );
      await wal.dao.insertOperatorIfAbsent(
        const Operator(
          id: 'op-cashier-01',
          displayName: 'Test Cashier',
          shortName: 'Cashier',
          role: OperatorRole.cashier,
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
          openingFloatMinor: 1500000,
          status: ShiftStatus.open,
          openedAtServerMs: nowMs,
          openedAtMonotonicMs: 0,
        ),
      );
      await wal.commitOrderAndLegs(
        order: Order(
          id: 'ord-dangling-01',
          receiptNumber: 'RCP-0001',
          shiftId: 'shift-01',
          operatorId: 'op-cashier-01',
          subtotalMinor: 48000,
          discountMode: DiscountMode.none,
          discountMinor: 0,
          netTaxableMinor: 48000,
          taxMinor: 5280,
          cashRoundingMinor: 0,
          mdrMinor: 0,
          totalMinor: 53280,
          refundableRemainingMinor: 53280,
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
            amountMinor: 53280,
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
