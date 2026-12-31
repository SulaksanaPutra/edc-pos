import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_saga_state.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/ports/held_order_repository_port.dart';

import 'support/store_money_fixtures.dart';

final class _NoHeldOrders extends Fake implements HeldOrderRepositoryPort {}

CartBloc _openCart([CartState? initialState]) => CartBloc(
  settings: idrStoreMoney,
  heldOrderDao: _NoHeldOrders(),
  clock: FakeDualClock(),
  shiftId: 'shift-1',
  operatorId: 'op-1',
  initialState: initialState,
);

PaymentLeg _leg(int index, PaymentLegState state) => PaymentLeg(
  id: 'leg-$index',
  orderId: 'ord-1',
  legIndex: index,
  idempotencyKey: 'idem-$index',
  tenderType: TenderType.edcCard,
  amountMinor: const Money(1000, idr),
  fsmState: state,
  fsmRank: state.rank,
  serverEventSeq: 0,
  createdAtServerMs: 0,
  updatedAtServerMs: 0,
);

void main() {
  test('the register gets the basket back once after a cancelled payment', () async {
    final before = _openCart()
      ..add(const CartCustomItemAdded(name: 'Manicure', unitPriceMinor: 120000));
    addTearDown(before.close);
    await before.stream.first;
    final coordinator = AppRouteCoordinator()..setPendingCart(before.state, TenderType.qris);
    addTearDown(coordinator.dispose);

    final after = _openCart(coordinator.takePendingCart());
    addTearDown(after.close);
    expect(after.state.items, before.state.items);
    expect(after.state.totalMinor, before.state.totalMinor);
    expect(coordinator.takePendingCart(), isNull);
  });

  for (final state in PaymentLegState.values) {
    final isSafe = const <PaymentLegState>{
      PaymentLegState.initiated,
      PaymentLegState.failed,
      PaymentLegState.expired,
      PaymentLegState.reversed,
    }.contains(state);
    test('a stopped split payment with a ${state.name} part is '
        '${isSafe ? 'safe' : 'not safe'} to start over', () {
      final saga = CheckoutSagaState(
        legs: <PaymentLeg>[_leg(0, state), _leg(1, PaymentLegState.initiated)],
      );
      expect(saga.isSafeToStartOver, isSafe);
    });
  }
}
