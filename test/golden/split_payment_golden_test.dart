import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/gateway/simulated_connectivity_adapter.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/payment_route_host.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/application/pin_attempt_log.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/features/payment_execution/presentation/widgets/saga_stepper.dart';
import 'package:pos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/ports/connectivity_port.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

const bool _compareGoldens = bool.fromEnvironment('POS_GOLDEN_COMPARE');

const Operator _operator = Operator(
  id: 'op-1',
  displayName: 'Cashier',
  shortName: 'Cashier',
  role: OperatorRole.staff,
  pinHash: 'sha256:test',
);

const ShiftSession _shift = ShiftSession(
  id: 'shift-1',
  terminalId: 'TERM-TEST-01',
  batchNumber: 1,
  batchStatus: BatchStatus.open,
  ownerOperatorId: 'op-1',
  activeOperatorId: 'op-1',
  openingFloatMinor: zeroIdr,
  status: ShiftStatus.open,
  openedAtServerMs: 1735000000000,
  openedAtMonotonicMs: 1000,
);

const CartState _cart = CartState(
  pricing: OrderPricingBreakdown(
    depositPaidMinor: zeroIdr,
    tax: idrTax,
    subtotalMinor: Money(100000, idr),
    discountMode: DiscountMode.none,
    discountMinor: zeroIdr,
    netTaxableMinor: Money(100000, idr),
    taxMinor: Money(11000, idr),
    preRoundingTotalMinor: Money(111000, idr),
    cashRoundingMinor: zeroIdr,
    totalMinor: Money(111000, idr),
    mdrMinor: zeroIdr,
    hasCashTender: false,
  ),
);

enum _Scene {
  processing('split_payment_processing', null),
  declined('split_payment_declined', 'Payment 2 did not go through.'),
  unconfirmed('split_payment_unconfirmed', 'Payment 2 may have been charged.'),
  saveFailed('split_payment_save_failed', 'The customer has already been charged');

  const _Scene(this.fileName, this.errorText);

  final String fileName;
  final String? errorText;
}

final class _SceneEdc extends Fake implements EdcDriverPort {
  _SceneEdc(this.scene);

  final _Scene scene;

  @override
  Future<bool> checkConnection() async => true;

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) {
    EdcFrame frame(EdcTerminalPhase phase) =>
        EdcFrame(phase: phase, sanitizedMessage: 'Done', approvalCode: 'APPR1');
    return switch (scene) {
      _Scene.processing => Stream<EdcFrame>.fromFuture(Completer<EdcFrame>().future),
      _Scene.declined => Stream<EdcFrame>.value(frame(EdcTerminalPhase.declined)),
      _Scene.unconfirmed => Stream<EdcFrame>.value(frame(EdcTerminalPhase.disconnected)),
      _Scene.saveFailed => Stream<EdcFrame>.value(frame(EdcTerminalPhase.approved)),
    };
  }
}

final class _SceneWalDao extends WalDao {
  _SceneWalDao(super.db, this.scene);

  final _Scene scene;

  @override
  Future<void> markOrderPaid(Order order) async {
    if (scene == _Scene.saveFailed) {
      throw StateError('disk full');
    }
    await super.markOrderPaid(order);
  }
}

final class _UnusedGateway extends Fake implements PaymentGatewayPort {}

void main() {
  for (final scene in _Scene.values) {
    for (final viewport in const <Size>[Size(1180, 820), Size(390, 844)]) {
      final tag = '${viewport.width.toInt()}x${viewport.height.toInt()}';
      testWidgets('split payment ${scene.name} matches the golden at $tag', (tester) async {
        tester.view.physicalSize = viewport;
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
          disableAnimations: true,
        );
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

        final database = PosDatabase(NativeDatabase.memory());
        addTearDown(database.close);
        final wal = _SceneWalDao(database, scene);
        await seedStore(database, operators: const <Operator>[_operator]);
        await wal.saveShiftSession(_shift);

        final locator = GetIt.asNewInstance()
          ..registerSingleton<WalRepositoryPort>(wal)
          ..registerSingleton<PinAttemptLog>(PinAttemptLog())
          ..registerSingleton<DualClock>(FakeDualClock())
          ..registerSingleton<PaymentGatewayPort>(_UnusedGateway())
          ..registerSingleton<EdcDriverPort>(_SceneEdc(scene))
          ..registerSingleton<ConnectivityPort>(SimulatedConnectivityAdapter());
        final coordinator =
            AppRouteCoordinator(
                sessionContext: SessionContext()..setTerminalConfig(idrTerminalConfig),
              )
              ..activeOperator = _operator
              ..activeShift = _shift
              ..setPendingCart(_cart, TenderType.edcCard, isSplit: true);
        addTearDown(coordinator.dispose);

        final boundaryKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            builder: idrMoneyBuilder,
            theme: PosTheme.light,
            home: RepaintBoundary(
              key: boundaryKey,
              child: PaymentRouteHost(locator: locator, coordinator: coordinator),
            ),
          ),
        );
        await tester.pumpAndSettle();

        tester.element(find.byType(SplitTenderOrchestratorModal)).read<CheckoutStagingBloc>()
          ..add(const CheckoutStagingTenderLegAdded(TenderType.cash, amountMinor: 50000))
          ..add(const CheckoutStagingTenderLegAdded(TenderType.edcCard, amountMinor: 61000));
        await tester.pumpAndSettle();
        final payButton = find.byKey(const ValueKey<String>('split-lock-and-pay-btn'));
        await tester.ensureVisible(payButton);
        await tester.pumpAndSettle();
        await tester.tap(payButton);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(SagaStepper), findsOneWidget);
        final banner = find.byKey(const ValueKey<String>('split-saga-error-banner'));
        final errorText = scene.errorText;
        if (errorText == null) {
          expect(find.text('Authorizing'), findsOneWidget);
          expect(banner, findsNothing);
        } else {
          expect(
            find.descendant(of: banner, matching: find.textContaining(errorText)),
            findsOneWidget,
          );
        }

        if (_compareGoldens) {
          await expectLater(
            find.byKey(boundaryKey),
            matchesGoldenFile('goldens/${scene.fileName}_$tag.png'),
          );
        }
      });
    }
  }
}
