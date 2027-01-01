import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/ledger_journal_engine.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';

import 'support/store_money_fixtures.dart';

const Operator _cashier = Operator(
  id: 'op-1',
  displayName: 'Test Cashier',
  shortName: 'Cashier',
  role: OperatorRole.staff,
  pinHash: 'none',
);

final ShiftSession _shift = ShiftSession(
  id: 'shift-1',
  terminalId: idrTerminalConfig.terminalId,
  batchNumber: 1,
  batchStatus: BatchStatus.open,
  ownerOperatorId: 'op-1',
  activeOperatorId: 'op-1',
  openingFloatMinor: zeroIdr,
  status: ShiftStatus.open,
  openedAtServerMs: 1,
  openedAtMonotonicMs: 1,
);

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
    await seedStore(db, operators: const <Operator>[_cashier]);
    await wal.saveShiftSession(_shift);
    coordinator = AppRouteCoordinator()
      ..terminalConfig = idrTerminalConfig
      ..activeOperator = _cashier
      ..activeShift = _shift;
    cart = CartBloc(
      settings: idrStoreMoney,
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

  Future<Map<AccountCode, int>> pay(
    TenderType tender, {
    required int price,
    required int amountMinor,
    int cashRoundingMinor = 0,
  }) async {
    cart.add(CartCustomItemAdded(name: 'Lunch', unitPriceMinor: price));
    await pumpEventQueue();
    coordinator.setPendingCart(cart.state, tender);
    await coordinator.recordAndPersistPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: amountMinor,
      tenderType: tender,
      cashTenderedMinor: tender == TenderType.cash ? amountMinor : null,
      cashRoundingMinor: cashRoundingMinor,
    );
    final entries = await wal.getLedgerEntriesForOrder(coordinator.lastOrderId!);
    expect(LedgerJournalEngine.verifyLedger(entries, currency: idr).errors, isEmpty);
    final balances = <AccountCode, int>{};
    for (final entry in entries) {
      balances[entry.accountCode] =
          (balances[entry.accountCode] ?? 0) + entry.debitMinor.minor - entry.creditMinor.minor;
    }
    return balances;
  }

  test('a single payment records its tax', () async {
    expect(await pay(TenderType.qris, price: 100000, amountMinor: 111000), <AccountCode, int>{
      AccountCode.merchantClearing: 111000,
      AccountCode.grossSales: -100000,
      AccountCode.taxPayable: -11000,
    });
  });

  test('a rounded cash payment counts the rounding once', () async {
    expect(
      await pay(TenderType.cash, price: 100010, amountMinor: 111000, cashRoundingMinor: -11),
      <AccountCode, int>{
        AccountCode.cash: 111000,
        AccountCode.grossSales: -100010,
        AccountCode.taxPayable: -11001,
        AccountCode.roundingAdj: 11,
      },
    );
  });
}
