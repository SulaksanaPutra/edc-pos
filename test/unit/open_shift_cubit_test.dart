import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/notice.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'support/store_money_fixtures.dart';

class _MockWalRepository extends Mock implements WalRepositoryPort {}

class _MockAttestationPort extends Mock implements AttestationPort {}

void main() {
  const identity = OpenShiftTerminalIdentity(
    storeName: 'Dummy Store',
    branchCode: '104',
    terminalId: 'AGT-9942',
  );
  const config = TerminalConfig(
    moneySettings: idrStoreMoney,
    terminalId: 'AGT-9942',
    storeName: 'Dummy Store',
    branchCode: '104',
    registerLabel: 'Reg 01',
    defaultFloatMinor: Money(1500000, idr),
  );
  final cashier = Operator(
    id: 'op-cashier-01',
    displayName: 'Ayu Pratiwi',
    shortName: 'Ayu P.',
    role: OperatorRole.staff,
    pinHash: Sha256Hasher.digestHex('op-cashier-01:123456'),
  );
  final supervisor = Operator(
    id: 'op-sup-01',
    displayName: 'Made Wijaya',
    shortName: 'Made W.',
    role: OperatorRole.supervisor,
    pinHash: Sha256Hasher.digestHex('op-sup-01:654321'),
  );

  setUpAll(() {
    registerFallbackValue(
      const ShiftSession(
        id: 'fallback',
        terminalId: 'AGT-9942',
        batchNumber: 1,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-cashier-01',
        activeOperatorId: 'op-cashier-01',
        openingFloatMinor: Money(1500000, idr),
        status: ShiftStatus.open,
        openedAtServerMs: 0,
        openedAtMonotonicMs: 0,
      ),
    );
  });

  OpenShiftBloc buildBloc({
    required _MockWalRepository wal,
    required _MockAttestationPort attestation,
    FakeDualClock? clock,
    int? priorDropMinor,
    void Function(ShiftSession shift)? onShiftOpened,
  }) {
    return OpenShiftBloc(
      walRepository: wal,
      attestationPort: attestation,
      dualClock: clock ?? FakeDualClock(),
      initialIdentity: identity,
      priorDropMinor: priorDropMinor,
      onShiftOpened: onShiftOpened,
    );
  }

  void stubHealthyBoot(_MockWalRepository wal, _MockAttestationPort attestation) {
    when(wal.getTerminalConfig).thenAnswer((_) async => config);
    when(wal.getActiveOperators).thenAnswer((_) async => <Operator>[cashier, supervisor]);
    when(wal.getActiveShift).thenAnswer((_) async => null);
    when(wal.getNextBatchNumber).thenAnswer((_) async => 1);
    when(wal.getUnresolvedLegs).thenAnswer((_) async => <PaymentLeg>[]);
    when(wal.getLatestEodReconciliation).thenAnswer((_) async => null);
    when(() => wal.saveShiftSession(any())).thenAnswer((_) async {});
    when(attestation.verifyIntegrity).thenAnswer(
      (_) async => const AttestationResult(
        isDeviceTrusted: true,
        isSimBound: true,
        serverEpochMs: 1735000005000,
        deviceClockDriftMs: 120,
      ),
    );
  }

  test('opens shift with valid salted PIN and persists ShiftSession(OPEN)', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    ShiftSession? opened;
    final bloc = buildBloc(wal: wal, attestation: attestation, onShiftOpened: (s) => opened = s);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    for (final d in '123456'.split('')) {
      bloc.add(OpenShiftPinDigitPressed(d));
    }
    bloc.add(const OpenShiftSubmitted());
    await pumpEventQueue();

    expect(opened?.status, ShiftStatus.open);
    expect(bloc.state.committedShift?.openingFloatMinor, const Money(1500000, idr));
    verify(() => wal.saveShiftSession(any())).called(1);
  });

  test('does not open a shift before store settings are loaded', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    when(wal.getTerminalConfig).thenAnswer((_) async => null);
    final bloc = buildBloc(wal: wal, attestation: attestation);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    for (final d in '123456'.split('')) {
      bloc.add(OpenShiftPinDigitPressed(d));
    }
    bloc.add(const OpenShiftSubmitted());
    await pumpEventQueue();

    expect(bloc.state.isSubmitting, isFalse);
    expect(bloc.state.errorMessage, const Notice(NoticeCode.storeSettingsMissing));
    verifyNever(() => wal.saveShiftSession(any()));
  });

  test('rejects invalid PIN, increments failure counter, and clears entry', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    final bloc = buildBloc(wal: wal, attestation: attestation);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    for (final d in '999999'.split('')) {
      bloc.add(OpenShiftPinDigitPressed(d));
    }
    bloc.add(const OpenShiftSubmitted());
    await pumpEventQueue();

    expect(bloc.state.committedShift, isNull);
    expect(bloc.state.enteredPin, isEmpty);
    expect(bloc.state.pinAttemptsFailed, 1);
    expect(bloc.state.pinError, const Notice(NoticeCode.pinAttemptFailed, count: 1));
    verifyNever(() => wal.saveShiftSession(any()));
  });

  test('enforces single-active-shift invariant when OPEN shift exists', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    when(wal.getActiveShift).thenAnswer(
      (_) async => const ShiftSession(
        id: 'existing',
        terminalId: 'AGT-9942',
        batchNumber: 1,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'op-cashier-01',
        activeOperatorId: 'op-cashier-01',
        openingFloatMinor: Money(1500000, idr),
        status: ShiftStatus.open,
        openedAtServerMs: 1,
        openedAtMonotonicMs: 1,
      ),
    );
    final bloc = buildBloc(wal: wal, attestation: attestation);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    expect(bloc.state.hasExistingActiveShift, isTrue);
    expect(bloc.state.canOpenShift, isFalse);
    expect(bloc.state.errorMessage, isNotNull);
    verifyNever(() => wal.saveShiftSession(any()));
  });

  test('closes leftover guest shift on initialize so staff can open a shift', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    when(wal.getActiveShift).thenAnswer(
      (_) async => const ShiftSession(
        id: 'guest-shift-12345',
        terminalId: 'AGT-9942',
        batchNumber: 1,
        batchStatus: BatchStatus.open,
        ownerOperatorId: 'guest',
        activeOperatorId: 'guest',
        openingFloatMinor: zeroIdr,
        status: ShiftStatus.open,
        openedAtServerMs: 1,
        openedAtMonotonicMs: 1,
      ),
    );
    final bloc = buildBloc(wal: wal, attestation: attestation);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    expect(bloc.state.hasExistingActiveShift, isFalse);
    expect(bloc.state.errorMessage, isNull);
    final captured = verify(() => wal.saveShiftSession(captureAny())).captured;
    expect(captured, hasLength(1));
    final closedGuest = captured.single as ShiftSession;
    expect(closedGuest.id, 'guest-shift-12345');
    expect(closedGuest.status, ShiftStatus.closed);

    for (final d in '123456'.split('')) {
      bloc.add(OpenShiftPinDigitPressed(d));
    }
    await pumpEventQueue();
    expect(bloc.state.canOpenShift, isTrue);
  });

  test('supports badge scan, float presets, and rejects negative float', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    final bloc = buildBloc(wal: wal, attestation: attestation, priorDropMinor: 2000000);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    bloc.add(const OpenShiftBadgePayloadScanned('badge:op-sup-01'));
    await pumpEventQueue();
    expect(bloc.state.selectedOperator?.id, 'op-sup-01');
    bloc.add(const OpenShiftBadgePayloadScanned('pos:badge:OP-CASHIER-01'));
    await pumpEventQueue();
    expect(bloc.state.selectedOperator?.id, 'op-cashier-01');
    bloc.add(const OpenShiftBadgePayloadScanned('op:op-sup-01'));
    await pumpEventQueue();
    expect(bloc.state.selectedOperator?.id, 'op-sup-01');
    bloc.add(const OpenShiftBadgePayloadScanned('op-unknown-99'));
    await pumpEventQueue();
    expect(bloc.state.errorMessage, isNotNull);
    bloc.add(const OpenShiftPriorDropFloatSelected());
    await pumpEventQueue();
    expect(bloc.state.openingFloatMinor, 2000000);
    bloc.add(const OpenShiftDefaultFloatSelected());
    await pumpEventQueue();
    expect(bloc.state.openingFloatMinor, 1500000);
    bloc.add(const OpenShiftOpeningFloatChanged(-100));
    await pumpEventQueue();
    expect(bloc.state.openingFloatMinor, 1500000);
  });

  test('loads priorDropMinor from latest EOD reconciliation when not explicitly passed', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    when(wal.getLatestEodReconciliation).thenAnswer(
      (_) async => const EodReconciliation(
        id: 'eod-prev',
        shiftId: 'shift-prev',
        batchNumber: 1,
        cardWalTotalMinor: zeroIdr,
        cardEdcTotalMinor: zeroIdr,
        cardAcquirerTotalMinor: zeroIdr,
        cardVarianceMinor: zeroIdr,
        qrisWalletWalTotalMinor: zeroIdr,
        qrisWalletAcquirerTotalMinor: zeroIdr,
        qrisWalletVarianceMinor: zeroIdr,
        expectedCashMinor: Money(1200000, idr),
        countedCashMinor: Money(1250000, idr),
        cashVarianceMinor: Money(50000, idr),
        auditPackHash: 'hash-prev',
        closedAtServerMs: 1735000000000,
      ),
    );
    final bloc = buildBloc(wal: wal, attestation: attestation);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    expect(bloc.state.priorDropMinor, 1250000);
    bloc.add(const OpenShiftPriorDropFloatSelected());
    await pumpEventQueue();
    expect(bloc.state.openingFloatMinor, 1250000);
  });

  test('blocks on clock skew > 2s and recovers on resyncClock', () async {
    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    stubHealthyBoot(wal, attestation);
    when(attestation.verifyIntegrity).thenAnswer(
      (_) async => const AttestationResult(
        isDeviceTrusted: true,
        isSimBound: true,
        serverEpochMs: 1735000005000,
        deviceClockDriftMs: 3500,
      ),
    );
    final bloc = buildBloc(wal: wal, attestation: attestation);
    addTearDown(bloc.close);

    bloc.add(const OpenShiftInitialized());
    await pumpEventQueue();
    expect(bloc.state.preFlight.isClockSkewBlocked, isTrue);
    expect(bloc.state.isPinPadLocked, isTrue);

    when(attestation.verifyIntegrity).thenAnswer(
      (_) async => const AttestationResult(
        isDeviceTrusted: true,
        isSimBound: true,
        serverEpochMs: 1735000008000,
        deviceClockDriftMs: 150,
      ),
    );
    bloc.add(const OpenShiftClockResyncRequested());
    await pumpEventQueue();
    expect(bloc.state.preFlight.isClockSkewBlocked, isFalse);
    expect(bloc.state.preFlight.allChecksPassed, isTrue);
  });
}
