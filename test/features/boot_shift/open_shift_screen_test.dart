import 'package:aegistill_mpos/core/theme/aegistill_theme.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_status_pill.dart';
import 'package:aegistill_mpos/core/ui/primitives/aegis_surface_card.dart';
import 'package:aegistill_mpos/core/time/fake_dual_clock.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/domain/enums/batch_status.dart';
import 'package:aegistill_mpos/domain/enums/operator_role.dart';
import 'package:aegistill_mpos/domain/enums/shift_status.dart';
import 'package:aegistill_mpos/domain/ledger/sha256_hasher.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_cubit.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/open_shift_state.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:aegistill_mpos/ports/attestation_port.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockWalRepository extends Mock implements WalRepositoryPort {}

class _MockAttestationPort extends Mock implements AttestationPort {}

void main() {
  const identity = OpenShiftTerminalIdentity(
    storeName: 'Dummy Store',
    branchCode: '104',
    terminalId: 'AGT-9942',
  );
  const config = TerminalConfig(
    terminalId: 'AGT-9942',
    storeName: 'Dummy Store',
    branchCode: '104',
    registerLabel: 'Reg 01',
    defaultFloatMinor: 1500000,
  );
  final cashier = Operator(
    id: 'op-cashier-01',
    displayName: 'Ayu Pratiwi',
    shortName: 'Ayu P.',
    role: OperatorRole.cashier,
    pinHash: Sha256Hasher.digestHex('op-cashier-01:123456'),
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
        openingFloatMinor: 1500000,
        status: ShiftStatus.open,
        openedAtServerMs: 0,
        openedAtMonotonicMs: 0,
      ),
    );
  });

  Future<OpenShiftCubit> pumpScreen(
    WidgetTester tester, {
    required Size viewport,
    int driftMs = 100,
    bool deviceTrusted = true,
    ValueChanged<ShiftSession>? onAuthenticated,
    VoidCallback? onOpenTerminalHealth,
  }) async {
    tester.view.physicalSize = viewport;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final wal = _MockWalRepository();
    final attestation = _MockAttestationPort();
    when(wal.getTerminalConfig).thenAnswer((_) async => config);
    when(wal.getActiveOperators).thenAnswer((_) async => <Operator>[cashier]);
    when(wal.getActiveShift).thenAnswer((_) async => null);
    when(wal.getUnresolvedLegs).thenAnswer((_) async => <PaymentLeg>[]);
    when(() => wal.saveShiftSession(any())).thenAnswer((_) async {});
    when(attestation.verifyIntegrity).thenAnswer(
      (_) async => AttestationResult(
        isDeviceTrusted: deviceTrusted,
        isSimBound: true,
        serverEpochMs: 1735000005000,
        deviceClockDriftMs: driftMs,
      ),
    );

    final cubit = OpenShiftCubit(
      walRepository: wal,
      attestationPort: attestation,
      dualClock: FakeDualClock(),
      initialIdentity: identity,
    );
    await cubit.initialize();
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AegisTheme.light,
        home: BlocProvider<OpenShiftCubit>.value(
          value: cubit,
          child: OpenShiftScreen(
            onAuthenticated: onAuthenticated,
            onOpenTerminalHealth: onOpenTerminalHealth,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders OpenShiftScreen cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          await pumpScreen(tester, viewport: viewport);
          expect(find.textContaining('Dummy Store'), findsAtLeastNWidgets(1));
          expect(find.text('Enter 6-Digit Passcode'), findsOneWidget);
          expect(find.byKey(const ValueKey<String>('open-shift-cta')), findsOneWidget);
          expect(tester.takeException(), isNull);
        } finally {
          handle.dispose();
        }
      },
    );
  }

  testWidgets('stretches passcode card vertically and hides branch/terminal ID on tablet', (
    tester,
  ) async {
    await pumpScreen(tester, viewport: const Size(1180, 820));
    expect(find.text('Dummy Store'), findsOneWidget);
    expect(find.textContaining('104'), findsNothing);
    expect(find.text('AGT-9942'), findsNothing);

    final pills = tester.widgetList<AegisStatusPill>(find.byType(AegisStatusPill)).toList();
    expect(pills, hasLength(3));
    for (final pill in pills) {
      expect(pill.showDot, isFalse);
      expect(pill.tone, AegisStatusTone.neutral);
    }

    final pinCardFinder = find
        .ancestor(
          of: find.text('Enter 6-Digit Passcode'),
          matching: find.byType(AegisSurfaceCard),
        )
        .first;
    expect(tester.getSize(pinCardFinder).height, greaterThanOrEqualTo(700));
    expect(tester.takeException(), isNull);
  });

  testWidgets('remains scrollable without overflow on shorter tablet viewport', (tester) async {
    await pumpScreen(tester, viewport: const Size(1180, 480));
    expect(find.text('Enter 6-Digit Passcode'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders fatal attestation lockdown banner when device untrusted', (tester) async {
    await pumpScreen(tester, viewport: const Size(1180, 820), deviceTrusted: false);
    expect(find.byKey(const ValueKey<String>('fatal-attestation-banner')), findsOneWidget);
    expect(find.text('Enter 6-Digit Passcode'), findsNothing);
    final integrityPill = tester.widget<AegisStatusPill>(
      find.widgetWithText(AegisStatusPill, 'Integrity Alert'),
    );
    expect(integrityPill.tone, AegisStatusTone.critical);
  });

  testWidgets('renders clock skew banner when drift exceeds 2.0s', (tester) async {
    await pumpScreen(tester, viewport: const Size(1180, 820), driftMs: 3200);
    expect(find.byKey(const ValueKey<String>('clock-skew-banner')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('resync-clock-btn')), findsOneWidget);
    final skewPill = tester.widget<AegisStatusPill>(
      find.widgetWithText(AegisStatusPill, 'Clock Skew'),
    );
    expect(skewPill.tone, AegisStatusTone.warning);
  });
}
