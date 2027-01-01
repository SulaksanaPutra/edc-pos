import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/application/bloc_register_cart_gateway.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/supervisor_console/application/shift_sales_loader.dart';
import 'package:pos/ports/booking_check_in_port.dart';

import 'support/store_money_fixtures.dart';

const StoreMoneySettings _clubMoney = StoreMoneySettings(
  currency: idr,
  tax: TaxRule(label: 'Tax & Service', basisPoints: 1759),
  cashRoundingStep: Money(50, idr),
  quickCash: <Money>[Money(100000, idr)],
  customAmountPresets: <Money>[Money(50000, idr)],
  offlineMaxSingleTicket: Money(1000000, idr),
  offlineMaxCumulativeExposure: Money(5000000, idr),
);

const TerminalConfig _config = TerminalConfig(
  terminalId: 'TERM-TEST-01',
  branchCode: 'BR-01',
  storeName: 'Test Club',
  registerLabel: 'Register 1',
  defaultFloatMinor: zeroIdr,
  moneySettings: _clubMoney,
);

const Operator _cashier = Operator(
  id: 'op-1',
  displayName: 'Test Cashier',
  shortName: 'Cashier',
  role: OperatorRole.staff,
  pinHash: 'none',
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
  openedAtServerMs: 1,
  openedAtMonotonicMs: 1,
);

const Booking _seat = Booking(
  bookingCode: 'BK-SEAT',
  guestName: 'Test Guest',
  totalAmountMinor: Money(2000000, idr),
  paidAmountMinor: Money(2000000, idr),
  remainingBalanceMinor: zeroIdr,
  creditMinor: Money(2000000, idr),
  status: BookingStatus.paid,
);

final class _CheckIn implements BookingCheckInPort {
  _CheckIn({this.error});

  final ResultError? error;
  final List<String> claimed = <String>[];

  @override
  Future<Result<Object>> confirmCheckIn({required String bookingCode, String? orderId}) async {
    claimed.add('$bookingCode/$orderId');
    final problem = error;
    return problem == null ? Ok<Object>(bookingCode) : Err<Object>(problem);
  }
}

void main() {
  late PosDatabase db;
  late WalDao wal;
  late HeldOrderDao held;
  late FakeDualClock clock;
  late CartBloc cart;
  late AppRouteCoordinator coordinator;

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    held = HeldOrderDao(db);
    clock = FakeDualClock();
    await seedStore(db, config: _config, operators: const <Operator>[_cashier]);
    await wal.saveShiftSession(_shift);
    coordinator = AppRouteCoordinator()
      ..terminalConfig = _config
      ..activeOperator = _cashier
      ..activeShift = _shift;
    cart = CartBloc(
      settings: _clubMoney,
      heldOrderDao: held,
      clock: clock,
      shiftId: _shift.id,
      operatorId: _cashier.id,
    )..add(const CartStarted());
    await pumpEventQueue();
  });

  tearDown(() async {
    await cart.close();
    coordinator.dispose();
    await held.dispose();
    await db.close();
  });

  Future<void> addToBill(int amount) async {
    cart.add(CartCustomItemAdded(name: 'Lunch', unitPriceMinor: amount));
    await pumpEventQueue();
  }

  Future<void> addCredit() async {
    cart.add(const CartBookingApplied(_seat));
    await pumpEventQueue();
  }

  Map<AccountCode, int> balances(List<LedgerEntry> entries) {
    final result = <AccountCode, int>{};
    for (final entry in entries) {
      result[entry.accountCode] =
          (result[entry.accountCode] ?? 0) + entry.debitMinor.minor - entry.creditMinor.minor;
    }
    return result;
  }

  Future<Map<AccountCode, int>> ledgerOf(String orderId) async {
    final entries = await wal.getLedgerEntriesForOrder(orderId);
    expect(LedgerJournalEngine.verifyLedger(entries, currency: idr).errors, isEmpty);
    return balances(entries);
  }

  test('credit is kept on an empty bill, adds no line, and can be cleared', () async {
    await addCredit();
    expect(cart.state.items, isEmpty);
    expect(cart.state.activeBooking, _seat);
    expect(cart.state.totalMinor, 0);

    await addToBill(2350000);
    expect(cart.state.taxMinor, 413365);
    expect(cart.state.depositPaidMinor, 2000000);
    expect(cart.state.totalMinor, 763365);

    cart.add(const CartCleared());
    await pumpEventQueue();
    expect(cart.state.activeBooking, isNull);
  });

  test('a held order keeps its credit and reports the booking as in use', () async {
    await addCredit();
    await addToBill(100000);
    cart.add(const CartOrderParked(note: 'Seat 4'));
    await pumpEventQueue(times: 60);
    expect(cart.state.activeBooking, isNull);
    expect(BlocRegisterCartGateway(cart).current.heldBookingCodes, <String>{'BK-SEAT'});

    cart.add(CartHeldOrderResumed(cart.state.heldOrders.single.id));
    await pumpEventQueue(times: 60);
    expect(cart.state.activeBooking, _seat);
    expect(cart.state.totalMinor, 0);
  });

  test('a cash payment records the credit, all the tax, and the rounding', () async {
    await addCredit();
    await addToBill(2350000);
    coordinator.setPendingCart(cart.state, TenderType.cash);
    await coordinator.recordAndPersistPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 763350,
      tenderType: TenderType.cash,
      cashTenderedMinor: 800000,
      cashRoundingMinor: -15,
    );

    final order = await wal.getOrderById(coordinator.lastOrderId!);
    expect(order?.depositPaidMinor, const Money(2000000, idr));
    expect(order?.totalMinor, const Money(763350, idr));
    expect(await ledgerOf(order!.id), <AccountCode, int>{
      AccountCode.cash: 763350,
      AccountCode.customerDeposits: 2000000,
      AccountCode.grossSales: -2350000,
      AccountCode.taxPayable: -413365,
      AccountCode.roundingAdj: 15,
    });
  });

  test('a bill covered by credit closes without a payment', () async {
    await addCredit();
    await addToBill(1000000);
    final checkIn = _CheckIn();
    final problem = await coordinator.closeBillWithNothingDue(
      walRepository: wal,
      checkInPort: checkIn,
      clock: clock,
      cart: cart.state,
    );

    expect(problem, isNull);
    final orderId = coordinator.lastOrderId!;
    expect(checkIn.claimed, <String>['BK-SEAT/$orderId']);
    final order = await wal.getOrderById(orderId);
    expect(order?.status, OrderStatus.paid);
    expect(order?.depositPaidMinor, const Money(1175900, idr));
    expect(await wal.getLegsForOrder(orderId), isEmpty);
    expect(await ledgerOf(orderId), <AccountCode, int>{
      AccountCode.customerDeposits: 1175900,
      AccountCode.grossSales: -1000000,
      AccountCode.taxPayable: -175900,
    });
    final sales = await ShiftSalesLoader(wal).load(_shift.id);
    expect(sales.totalMinor, 0);
    expect(sales.history.single.paymentMethod, PaymentMethodKind.nothingDue);
  });

  test('a bill stays open when the booking cannot be claimed', () async {
    await addCredit();
    await addToBill(1000000);
    final problem = await coordinator.closeBillWithNothingDue(
      walRepository: wal,
      checkInPort: _CheckIn(
        error: ResultError(message: 'used', code: NoticeCode.checkInAlreadyDone.wireValue),
      ),
      clock: clock,
      cart: cart.state,
    );

    expect(problem?.code, NoticeCode.checkInAlreadyDone);
    expect(coordinator.lastOrderId, isNull);
    expect(await wal.getCompletedOrders(_shift.id), isEmpty);
    expect(cart.state.activeBooking, _seat);
  });

  test('a bill with something left to pay cannot be closed without a payment', () async {
    await addToBill(1000);
    await expectLater(
      coordinator.closeBillWithNothingDue(
        walRepository: wal,
        checkInPort: _CheckIn(),
        clock: clock,
        cart: cart.state,
      ),
      throwsStateError,
    );
  });

  test('booking credit survives saving, and a used booking has none', () {
    expect(Booking.fromJson(_seat.toJson(), idr), _seat);
    expect(_seat.copyWith(status: BookingStatus.checkedIn).hasCredit, isFalse);
    expect(
      () => Booking.fromJson(<String, Object?>{..._seat.toJson(), 'creditMinor': -1}, idr),
      throwsFormatException,
    );
  });
}
