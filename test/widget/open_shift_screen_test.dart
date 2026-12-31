import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_status_pill.dart';
import 'package:pos/core/ui/primitives/pos_surface_card.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/ledger/sha256_hasher.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/bloc/open_shift_bloc.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/ports/attestation_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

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

  Future<OpenShiftBloc> pumpScreen(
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
    when(wal.getNextBatchNumber).thenAnswer((_) async => 1);
    when(wal.getUnresolvedLegs).thenAnswer((_) async => <PaymentLeg>[]);
    when(wal.getLatestEodReconciliation).thenAnswer((_) async => null);
    when(() => wal.saveShiftSession(any())).thenAnswer((_) async {});
    when(attestation.verifyIntegrity).thenAnswer(
      (_) async => AttestationResult(
        isDeviceTrusted: deviceTrusted,
        isSimBound: true,
        serverEpochMs: 1735000005000,
        deviceClockDriftMs: driftMs,
      ),
    );

    final bloc = OpenShiftBloc(
      walRepository: wal,
      attestationPort: attestation,
      dualClock: FakeDualClock(),
      initialIdentity: identity,
    )..add(const OpenShiftInitialized());
    await bloc.stream.firstWhere((state) => !state.isLoading);
    addTearDown(bloc.close);

    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: BlocProvider<OpenShiftBloc>.value(
          value: bloc,
          child: OpenShiftScreen(
            onAuthenticated: onAuthenticated,
            onOpenTerminalHealth: onOpenTerminalHealth,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return bloc;
  }

  for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
    testWidgets(
      'renders OpenShiftScreen cleanly at ${viewport.width.toInt()}x${viewport.height.toInt()}',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          await pumpScreen(tester, viewport: viewport);
          expect(find.textContaining('Dummy Store'), findsAtLeastNWidgets(1));
          if (viewport.width >= 900) {
            expect(find.text('Enter 6-Digit Passcode'), findsOneWidget);
            expect(find.byKey(const ValueKey<String>('open-shift-cta')), findsOneWidget);
          } else {
            expect(find.text('Enter 6-Digit Passcode'), findsNothing);
            expect(find.byKey(const ValueKey<String>('open-shift-login-cta')), findsOneWidget);
            expect(find.text('Login'), findsOneWidget);
            await tester.tap(find.byKey(const ValueKey<String>('open-shift-login-cta')));
            await tester.pumpAndSettle();
            expect(find.text('Enter 6-Digit Passcode'), findsOneWidget);
            expect(find.byKey(const ValueKey<String>('open-shift-cta')), findsOneWidget);
          }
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

    final pills = tester.widgetList<PosStatusPill>(find.byType(PosStatusPill)).toList();
    expect(pills, hasLength(1));
    expect(pills.single.showDot, isFalse);
    expect(pills.single.tone, StatusTone.neutral);

    final pinCardFinder = find
        .ancestor(of: find.text('Enter 6-Digit Passcode'), matching: find.byType(PosSurfaceCard))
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
    final integrityPill = tester.widget<PosStatusPill>(
      find.widgetWithText(PosStatusPill, 'Integrity Alert'),
    );
    expect(integrityPill.tone, StatusTone.critical);
  });

  testWidgets('renders clock skew banner when drift exceeds 2.0s', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpScreen(tester, viewport: const Size(1180, 820), driftMs: 3200);
    expect(find.byKey(const ValueKey<String>('clock-skew-banner')), findsOneWidget);
    expect(find.byKey(const ValueKey<String>('resync-clock-btn')), findsOneWidget);
    final skewPill = tester.widget<PosStatusPill>(find.widgetWithText(PosStatusPill, 'Clock Skew'));
    expect(skewPill.tone, StatusTone.warning);
  });
}
