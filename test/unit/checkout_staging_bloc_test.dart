import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/checkout_cart_line.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_bloc.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_event.dart';
import 'package:pos/ports/connectivity_port.dart';

import 'support/store_money_fixtures.dart';

final class _FakeConnectivityPort implements ConnectivityPort {
  _FakeConnectivityPort(this._current);

  final StreamController<ConnectivityState> _controller =
      StreamController<ConnectivityState>.broadcast();
  final ConnectivityState _current;

  @override
  Stream<ConnectivityState> get statusStream => _controller.stream;

  @override
  Future<ConnectivityState> currentStatus() async => _current;

  @override
  Future<void> dispose() => _controller.close();
}

CheckoutCartSnapshot _buildCart(int preRoundingTotalMinor) {
  return CheckoutCartSnapshot(
    items: <CheckoutCartLine>[
      CheckoutCartLine(
        id: 'line-1',
        sku: 'ITEM-001',
        name: 'Kopi Susu',
        unitPriceMinor: Money(preRoundingTotalMinor, idr),
        quantity: 1,
      ),
    ],
    pricing: OrderPricingBreakdown(
      depositPaidMinor: zeroIdr,
      tax: idrTax,
      subtotalMinor: Money(preRoundingTotalMinor, idr),
      discountMode: DiscountMode.none,
      discountMinor: zeroIdr,
      netTaxableMinor: Money(preRoundingTotalMinor, idr),
      taxMinor: zeroIdr,
      preRoundingTotalMinor: Money(preRoundingTotalMinor, idr),
      cashRoundingMinor: zeroIdr,
      totalMinor: Money(preRoundingTotalMinor, idr),
      mdrMinor: zeroIdr,
      hasCashTender: false,
    ),
  );
}

Future<void> _seedShift(WalDao repo) async {
  await repo.insertTerminalConfigIfAbsent(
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
  await repo.insertOperatorIfAbsent(
    const Operator(
      id: 'op-cashier-01',
      displayName: 'Test Cashier',
      shortName: 'Cashier',
      role: OperatorRole.staff,
      pinHash: 'sha256:test',
    ),
  );
  await repo.saveShiftSession(
    const ShiftSession(
      id: 'shift-1',
      terminalId: 'POS-TEST-01',
      batchNumber: 1,
      batchStatus: BatchStatus.open,
      ownerOperatorId: 'op-cashier-01',
      activeOperatorId: 'op-cashier-01',
      openingFloatMinor: Money(1500000, idr),
      status: ShiftStatus.open,
      openedAtServerMs: 1735000000000,
      openedAtMonotonicMs: 0,
    ),
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  group('CheckoutStagingBloc', () {
    test('auto-populates remainder and updates synchronously on leg edits', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalDao(db);
      await _seedShift(repo);
      final connectivity = _FakeConnectivityPort(ConnectivityState.online);
      addTearDown(connectivity.dispose);
      var seq = 0;
      final bloc = CheckoutStagingBloc(
        settings: idrStoreMoney,
        connectivityPort: connectivity,
        walRepository: repo,
        clock: FakeDualClock(),
        idGenerator: () => 'id-${++seq}',
      );
      addTearDown(bloc.close);

      bloc.add(
        CheckoutStagingStarted(
          cartSnapshot: _buildCart(100000),
          shiftId: 'shift-1',
          operatorId: 'op-cashier-01',
          isEdcConnected: true,
        ),
      );
      await _flush();

      bloc.add(const CheckoutStagingTenderLegAdded(TenderType.edcCard));
      await _flush();
      expect(bloc.state.legs.length, 1);
      expect(bloc.state.legs.first.amountMinor, 100000);
      expect(bloc.state.remainingToAllocateMinor, 0);

      bloc.add(
        CheckoutStagingTenderLegAmountChanged(legId: bloc.state.legs.first.id, amountMinor: 40000),
      );
      await _flush();
      expect(bloc.state.remainingToAllocateMinor, 60000);

      bloc.add(const CheckoutStagingTenderLegAdded(TenderType.qris));
      await _flush();
      expect(bloc.state.legs.length, 2);
      expect(bloc.state.legs.last.amountMinor, 60000);
      expect(bloc.state.remainingToAllocateMinor, 0);
    });

    test('splits indivisible Rp 100.001 evenly using Hare-Niemeyer conservation', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalDao(db);
      await _seedShift(repo);
      final connectivity = _FakeConnectivityPort(ConnectivityState.online);
      addTearDown(connectivity.dispose);
      final bloc = CheckoutStagingBloc(
        settings: idrStoreMoney,
        connectivityPort: connectivity,
        walRepository: repo,
        clock: FakeDualClock(),
      );
      addTearDown(bloc.close);

      bloc.add(
        CheckoutStagingStarted(
          cartSnapshot: _buildCart(100001),
          shiftId: 'shift-1',
          operatorId: 'op-cashier-01',
          isEdcConnected: true,
        ),
      );
      await _flush();

      bloc
        ..add(const CheckoutStagingTenderLegAdded(TenderType.edcCard))
        ..add(const CheckoutStagingTenderLegAdded(TenderType.qris))
        ..add(const CheckoutStagingTenderLegAdded(TenderType.virtualAccount))
        ..add(const CheckoutStagingSplitEvenlyRequested());
      await _flush();

      final amounts = bloc.state.legs.map((leg) => leg.amountMinor).toList(growable: false);
      expect(amounts, <int>[33334, 33334, 33333]);
      expect(amounts.fold<int>(0, (a, b) => a + b), 100001);
      expect(bloc.state.remainingToAllocateMinor, 0);
    });

    test('toggles dynamic Rp 50 cash rounding on add/remove Cash leg', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalDao(db);
      await _seedShift(repo);
      final connectivity = _FakeConnectivityPort(ConnectivityState.online);
      addTearDown(connectivity.dispose);
      final bloc = CheckoutStagingBloc(
        settings: idrStoreMoney,
        connectivityPort: connectivity,
        walRepository: repo,
        clock: FakeDualClock(),
      );
      addTearDown(bloc.close);

      bloc.add(
        CheckoutStagingStarted(
          cartSnapshot: _buildCart(100025),
          shiftId: 'shift-1',
          operatorId: 'op-cashier-01',
          isEdcConnected: true,
        ),
      );
      await _flush();
      expect(bloc.state.cashRoundingMinor, 0);
      expect(bloc.state.orderTotalMinor, 100025);

      bloc.add(const CheckoutStagingTenderLegAdded(TenderType.cash));
      await _flush();
      expect(bloc.state.cashRoundingMinor, -25);
      expect(bloc.state.orderTotalMinor, 100000);
      expect(bloc.state.legs.first.amountMinor, 100000);

      bloc.add(CheckoutStagingTenderLegRemoved(bloc.state.legs.first.id));
      await _flush();
      expect(bloc.state.cashRoundingMinor, 0);
      expect(bloc.state.orderTotalMinor, 100025);
    });

    test('gates offline rails and evaluates EDC offline caps', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalDao(db);
      await _seedShift(repo);
      final clock = FakeDualClock(initialMonotonicMs: 1000);
      final connectivity = _FakeConnectivityPort(ConnectivityState.offline);
      addTearDown(connectivity.dispose);
      final bloc = CheckoutStagingBloc(
        settings: idrStoreMoney,
        connectivityPort: connectivity,
        walRepository: repo,
        clock: clock,
      );
      addTearDown(bloc.close);

      bloc.add(
        CheckoutStagingStarted(
          cartSnapshot: _buildCart(600000),
          shiftId: 'shift-1',
          operatorId: 'op-cashier-01',
          isEdcConnected: true,
        ),
      );
      await _flush();

      expect(bloc.state.railAvailability[TenderType.qris]?.isAvailable, false);
      expect(
        bloc.state.railAvailability[TenderType.qris]?.unavailableReason,
        'Requires internet connection',
      );
      expect(bloc.state.railAvailability[TenderType.virtualAccount]?.isAvailable, false);

      bloc.add(const CheckoutStagingTenderLegAdded(TenderType.edcCard));
      await _flush();
      expect(bloc.state.railAvailability[TenderType.edcCard]?.isAvailable, false);
      expect(
        bloc.state.railAvailability[TenderType.edcCard]?.unavailableReason,
        contains('single-ticket'),
      );

      bloc.add(const CheckoutStagingEdcConnectionStatusChanged(isConnected: false));
      await _flush();
      expect(
        bloc.state.railAvailability[TenderType.edcCard]?.unavailableReason,
        'EDC terminal disconnected',
      );

      for (var i = 0; i < 10; i++) {
        final orderId = 'q-ord-$i';
        final legId = 'q-leg-$i';
        await repo.commitOrderAndLegs(
          order: Order(
            tax: idrTax,
            id: orderId,
            receiptNumber: 'Q-$i',
            shiftId: 'shift-1',
            operatorId: 'op-cashier-01',
            subtotalMinor: const Money(10000, idr),
            discountMode: DiscountMode.none,
            discountMinor: zeroIdr,
            netTaxableMinor: const Money(10000, idr),
            taxMinor: zeroIdr,
            cashRoundingMinor: zeroIdr,
            mdrMinor: zeroIdr,
            totalMinor: const Money(10000, idr),
            refundableRemainingMinor: const Money(10000, idr),
            status: OrderStatus.locked,
            version: 1,
            createdAtServerMs: 1735000000000,
            updatedAtServerMs: 1735000000000,
          ),
          lineItems: const <OrderLineItem>[],
          legs: <PaymentLeg>[
            PaymentLeg(
              id: legId,
              orderId: orderId,
              legIndex: 0,
              idempotencyKey: 'q-idem-$i',
              tenderType: TenderType.edcCard,
              amountMinor: const Money(10000, idr),
              fsmState: PaymentLegState.initiated,
              fsmRank: PaymentLegState.initiated.rank,
              serverEventSeq: 0,
              createdAtServerMs: 1735000000000,
              updatedAtServerMs: 1735000000000,
            ),
          ],
        );
        await repo.enqueueOfflineItem(
          OfflineQueueItem(
            id: 'q-item-$i',
            paymentLegId: legId,
            payloadJson: '{}',
            queuedAtMonotonicMs: 1000,
            ttlMs: 14400000,
            retryCount: 0,
            replayStatus: OfflineReplayStatus.queued,
          ),
        );
      }

      bloc
        ..add(const CheckoutStagingEdcConnectionStatusChanged(isConnected: true))
        ..add(const CheckoutStagingConnectivityStatusChanged(isOnline: false));
      await _flush();
      expect(
        bloc.state.railAvailability[TenderType.edcCard]?.unavailableReason,
        contains('queue cap'),
      );
    });

    test('coalesces double-tap within 750ms and commits 1 locked Order + legs', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final repo = WalDao(db);
      await _seedShift(repo);
      final connectivity = _FakeConnectivityPort(ConnectivityState.online);
      addTearDown(connectivity.dispose);
      final clock = FakeDualClock(initialMonotonicMs: 5000);
      var uuidSeq = 0;
      final bloc = CheckoutStagingBloc(
        settings: idrStoreMoney,
        connectivityPort: connectivity,
        walRepository: repo,
        clock: clock,
        idGenerator: () => '01940000-0000-7000-8000-${(++uuidSeq).toString().padLeft(12, '0')}',
      );
      addTearDown(bloc.close);

      bloc.add(
        CheckoutStagingStarted(
          cartSnapshot: _buildCart(50000),
          shiftId: 'shift-1',
          operatorId: 'op-cashier-01',
          isEdcConnected: true,
        ),
      );
      await _flush();

      bloc
        ..add(const CheckoutStagingTenderLegAdded(TenderType.edcCard))
        ..add(
          const CheckoutStagingTenderLegAmountChanged(
            legId: '01940000-0000-7000-8000-000000000001',
            amountMinor: 20000,
          ),
        )
        ..add(const CheckoutStagingTenderLegAdded(TenderType.qris));
      await _flush();

      bloc.add(const CheckoutStagingConfirmAndLockOrderRequested());
      clock.advanceMs(300);
      bloc.add(const CheckoutStagingConfirmAndLockOrderRequested());
      await _flush();

      final orderId = bloc.state.lockedOrderId;
      expect(orderId, isNotNull);
      expect(bloc.state.targetRoute, '/checkout/split');
      if (orderId == null) {
        fail('Expected lockedOrderId to be persisted');
      }

      final persistedOrder = await repo.getOrderById(orderId);
      expect(persistedOrder?.status, OrderStatus.locked);
      expect(persistedOrder?.totalMinor, const Money(50000, idr));

      final persistedLegs = await repo.getLegsForOrder(orderId);
      expect(persistedLegs.length, 2);
      expect(persistedLegs.every((leg) => leg.fsmState == PaymentLegState.initiated), true);
      expect(persistedLegs.map((leg) => leg.idempotencyKey).toSet().length, 2);
    });
  });
}
