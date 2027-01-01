import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/enums/coupon_discount_type.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/ports/coupon_port.dart';

import 'support/store_money_fixtures.dart';

const AppliedCoupon _coupon = AppliedCoupon(
  code: 'SPA20K',
  label: 'Spa promo',
  discountType: CouponDiscountType.fixed,
  discountValue: 20000,
  minSubtotalMinor: Money(100000, idr),
);

const Booking _booking = Booking(
  bookingCode: 'APT-104',
  guestName: 'Maya Kartika',
  totalAmountMinor: Money(650000, idr),
  paidAmountMinor: Money(100000, idr),
  remainingBalanceMinor: Money(550000, idr),
  status: BookingStatus.depositPaid,
);

final class _SpaCoupon extends Fake implements CouponPort {
  @override
  Future<Result<AppliedCoupon>> validateCoupon({
    required String code,
    required Money subtotalMinor,
  }) async => const Ok<AppliedCoupon>(_coupon);
}

Future<void> _seedShift(PosDatabase db) async {
  await seedStore(
    db,
    operators: const <Operator>[
      Operator(
        id: 'op-1',
        displayName: 'Cashier',
        shortName: 'Cashier',
        role: OperatorRole.staff,
        pinHash: 'sha256:test',
      ),
    ],
  );
  await WalDao(db).saveShiftSession(
    const ShiftSession(
      id: 'shift-1',
      terminalId: 'TERM-TEST-01',
      batchNumber: 1,
      batchStatus: BatchStatus.open,
      ownerOperatorId: 'op-1',
      activeOperatorId: 'op-1',
      openingFloatMinor: zeroIdr,
      status: ShiftStatus.open,
      openedAtServerMs: 1735000000000,
      openedAtMonotonicMs: 0,
    ),
  );
}

void main() {
  late PosDatabase db;
  late HeldOrderDao dao;
  late CartBloc cart;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    await _seedShift(db);
    dao = HeldOrderDao(db);
    cart = CartBloc(
      settings: idrStoreMoney,
      heldOrderDao: dao,
      couponPort: _SpaCoupon(),
      clock: FakeDualClock(),
      shiftId: 'shift-1',
      operatorId: 'op-1',
    );
  });

  tearDown(() async {
    await cart.close();
    await dao.dispose();
    await db.close();
  });

  Future<void> send(CartEvent event) async {
    cart.add(event);
    await Future<void>.delayed(const Duration(milliseconds: 40));
  }

  test('a resumed order keeps its coupon, appointment, deposit, and total', () async {
    await send(const CartBookingApplied(_booking));
    await send(const CartCouponRedeemed('SPA20K'));
    final heldTotal = cart.state.totalMinor;
    expect(cart.state.discountMinor, 20000);

    await send(const CartOrderParked(note: 'Table 1'));
    expect(cart.state.appliedCoupon, isNull);
    expect(cart.state.activeBooking, isNull);

    await send(CartHeldOrderResumed(cart.state.lastParkedOrderId!));
    expect(cart.state.appliedCoupon, _coupon);
    expect(cart.state.activeBooking, _booking);
    expect(cart.state.depositPaidMinor, 100000);
    expect(cart.state.totalMinor, heldTotal);
  });

  test('swapping two orders never mixes up their coupons', () async {
    await send(const CartCustomItemAdded(name: 'Hair Spa', unitPriceMinor: 350000));
    await send(const CartOrderParked(note: 'No coupon'));
    final plainOrderId = cart.state.lastParkedOrderId!;
    await send(const CartCustomItemAdded(name: 'Haircut', unitPriceMinor: 180000));
    await send(const CartCouponRedeemed('SPA20K'));
    final couponTotal = cart.state.totalMinor;

    await send(CartHeldOrderResumed(plainOrderId));
    expect(cart.state.appliedCoupon, isNull);
    expect(cart.state.discountMinor, 0);

    await send(CartHeldOrderResumed(cart.state.lastParkedOrderId!));
    expect(cart.state.appliedCoupon, _coupon);
    expect(cart.state.totalMinor, couponTotal);
  });

  test('an order with a coupon and appointment survives JSON', () async {
    await send(const CartBookingApplied(_booking));
    await send(const CartCouponRedeemed('SPA20K'));
    await send(const CartOrderParked(note: 'Table 1'));
    final order = (await dao.getHeldOrders('shift-1')).single;
    expect(Order.fromJson(order.toJson(), idr), order);
  });

  test('a database from the previous version gains the held order columns', () async {
    final folder = Directory.systemTemp.createTempSync('pos_db');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/pos.sqlite');
    final previous = PosDatabase(NativeDatabase(file));
    await _seedShift(previous);
    await previous.customStatement('ALTER TABLE orders DROP COLUMN held_coupon_json');
    await previous.customStatement('ALTER TABLE orders DROP COLUMN held_booking_json');
    await previous.customStatement('ALTER TABLE orders DROP COLUMN deposit_paid_minor');
    await previous.customStatement('ALTER TABLE terminal_configs DROP COLUMN booking_hours_json');
    await previous.customStatement('PRAGMA user_version = 1');
    await previous.close();

    final upgraded = PosDatabase(NativeDatabase(file));
    addTearDown(upgraded.close);
    final columns = await upgraded.customSelect('PRAGMA table_info(orders)').get();
    expect(
      columns.map((row) => row.read<String>('name')),
      containsAll(<String>['held_coupon_json', 'held_booking_json']),
    );
    expect((await WalDao(upgraded).getActiveShift())?.id, 'shift-1');
  });
}
