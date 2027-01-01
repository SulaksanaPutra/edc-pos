import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/order_reversal_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/ledger/single_payment_completer.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/bloc/boot_recovery_bloc.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals_loader.dart';
import 'package:pos/features/supervisor_console/application/shift_sales_loader.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

const Operator _cashier = Operator(
  id: 'op-cashier',
  displayName: 'Test Cashier',
  shortName: 'Cashier',
  role: OperatorRole.staff,
  pinHash: 'hash',
);

const ShiftSession _shift = ShiftSession(
  id: 'shift-1',
  terminalId: 'TERM-TEST-01',
  batchNumber: 1,
  batchStatus: BatchStatus.open,
  ownerOperatorId: 'op-cashier',
  activeOperatorId: 'op-cashier',
  openingFloatMinor: zeroIdr,
  status: ShiftStatus.open,
  openedAtServerMs: 1,
  openedAtMonotonicMs: 1,
);

Order _order(String id, {String? shiftId, String? resellerId, int amountMinor = 10000}) => Order(
  id: id,
  receiptNumber: '#$id',
  shiftId: shiftId,
  resellerId: resellerId,
  operatorId: 'op-cashier',
  subtotalMinor: Money(amountMinor, idr),
  discountMode: DiscountMode.none,
  discountMinor: zeroIdr,
  netTaxableMinor: Money(amountMinor, idr),
  tax: idrTax,
  taxMinor: zeroIdr,
  cashRoundingMinor: zeroIdr,
  mdrMinor: zeroIdr,
  totalMinor: Money(amountMinor, idr),
  refundableRemainingMinor: Money(amountMinor, idr),
  status: OrderStatus.locked,
  version: 1,
  createdAtServerMs: 1,
  updatedAtServerMs: 1,
);

PaymentLeg _leg(Order order, PaymentLegState state) => PaymentLeg(
  id: 'leg-${order.id}',
  orderId: order.id,
  legIndex: 1,
  idempotencyKey: 'key-${order.id}',
  tenderType: TenderType.qris,
  amountMinor: order.totalMinor,
  fsmState: state,
  fsmRank: state.rank,
  serverEventSeq: 0,
  createdAtServerMs: 1,
  updatedAtServerMs: 1,
);

final class _Terminal extends Fake implements EdcDriverPort {
  @override
  Future<EdcBatchTotals> queryBatchTotals() => throw const SocketException('offline');
}

final class _PaidGateway extends Fake implements PaymentGatewayPort {
  @override
  Future<GatewayPaymentResult> queryStatus({
    required String idempotencyKey,
    String? gatewayIntentId,
  }) async => const GatewayPaymentResult(state: PaymentLegState.paid, serverEventSeq: 1);
}

void main() {
  setUpAll(() => driftRuntimeOptions.dontWarnAboutMultipleDatabases = true);

  late PosDatabase db;
  late WalDao wal;

  Future<void> save(Order order, PaymentLegState state) => wal.commitOrderAndLegs(
    order: order,
    lineItems: const <OrderLineItem>[],
    legs: <PaymentLeg>[_leg(order, state)],
  );

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    await seedStore(db);
    await wal.insertOperatorIfAbsent(_cashier);
    await wal.insertOperatorIfAbsent(_cashier.copyWith(id: 'op-reseller'));
    await wal.saveShiftSession(_shift);
  });

  tearDown(() => db.close());

  test('a reseller order and its payment are saved without a shift', () async {
    await save(_order('RS-1', resellerId: 'op-reseller'), PaymentLegState.inFlight);

    final saved = await wal.getOrderById('RS-1');
    expect(saved?.shiftId, isNull);
    expect(saved?.resellerId, 'op-reseller');
    expect((await wal.getLegsForOrder('RS-1')).single.fsmState, PaymentLegState.inFlight);
  });

  test('an order without an owner, or with two owners, is refused', () async {
    expect(() => _order('BAD-1'), throwsA(isA<AssertionError>()));
    expect(
      () => _order('BAD-2', shiftId: 'shift-1', resellerId: 'op-reseller'),
      throwsA(isA<AssertionError>()),
    );
    final json = _order('OK-1', shiftId: 'shift-1').toJson();
    expect(Order.fromJson(json, idr).shiftId, 'shift-1');
    expect(
      () => Order.fromJson(<String, Object?>{...json, 'shiftId': null}, idr),
      throwsFormatException,
    );

    await save(_order('OK-1', shiftId: 'shift-1'), PaymentLegState.paid);
    for (final change in <String>['shift_id = NULL', "reseller_id = 'op-reseller'"]) {
      await expectLater(
        db.pragmaDao.executeStatement("UPDATE orders SET $change WHERE id = 'OK-1'"),
        throwsA(isA<Exception>()),
      );
    }
  });

  test('a cashier order without an open shift is still refused', () async {
    await expectLater(
      save(_order('POS-1', shiftId: ''), PaymentLegState.inFlight),
      throwsA(isA<Exception>()),
    );
  });

  test('shift sales and End of Day totals leave reseller orders out', () async {
    for (final (order, state) in <(Order, PaymentLegState)>[
      (_order('POS-1', shiftId: 'shift-1'), PaymentLegState.paid),
      (_order('RS-1', resellerId: 'op-reseller', amountMinor: 70000), PaymentLegState.paid),
      (_order('RS-2', resellerId: 'op-reseller', amountMinor: 90000), PaymentLegState.inFlight),
    ]) {
      await save(order, state);
      if (state == PaymentLegState.paid) {
        await wal.markOrderPaid(order.copyWith(status: OrderStatus.paid, version: 2));
      }
    }

    final sales = await ShiftSalesLoader(wal).load('shift-1');
    expect(sales.totalMinor, 10000);
    expect(sales.history.single.orderId, 'POS-1');

    final totals = await EndOfDayTotalsLoader(
      walRepository: wal,
      reversals: OrderReversalDao(db),
      edcDriver: _Terminal(),
      paymentGateway: _PaidGateway(),
    ).load(_shift);
    expect(totals.paidLegs.single.orderId, 'POS-1');
    expect(totals.digitalSales, const Money(10000, idr));
    expect(totals.unfinishedPaymentCount, 0);
  });

  test('an unfinished reseller payment is finished after a restart', () async {
    await save(_order('RS-1', resellerId: 'op-reseller'), PaymentLegState.inFlight);
    final bloc = BootRecoveryBloc(
      walRepository: wal,
      paymentGateway: _PaidGateway(),
      dualClock: FakeDualClock(),
      terminalId: 'TERM-TEST-01',
      closeSplitPayment: (_) async => false,
      autoStartTicker: false,
    );
    addTearDown(bloc.close);

    bloc.add(const BootRecoveryWalScanned());
    await bloc.stream.firstWhere((state) => state.unresolvedLegs.isNotEmpty);
    bloc.add(const BootRecoveryLegReconciliationRequested());
    await bloc.stream.firstWhere((state) => state.resolvedCount == 1);

    expect((await wal.getOrderById('RS-1'))?.status, OrderStatus.paid);
    expect(await wal.getUnresolvedLegs(), isEmpty);
    expect(await wal.getLedgerEntriesForOrder('RS-1'), hasLength(2));
  });

  test('orders saved before resellers existed keep their shift after the update', () async {
    final folder = await Directory.systemTemp.createTemp('pos_migration');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/pos.sqlite');

    final old = PosDatabase(NativeDatabase(file));
    final oldWal = WalDao(old);
    await seedStore(old);
    await oldWal.insertOperatorIfAbsent(_cashier);
    await oldWal.saveShiftSession(_shift);
    final order = _order('POS-1', shiftId: 'shift-1');
    await oldWal.commitOrderAndLegs(
      order: order,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[_leg(order, PaymentLegState.paid)],
    );
    final table = (await old.pragmaDao.selectRows(
      "SELECT sql FROM sqlite_master WHERE name = 'orders'",
    )).single['sql']!.toString();
    final columns = (await old.pragmaDao.selectRows('PRAGMA table_info(orders)'))
        .map((row) => row['name'])
        .where((name) => !'$name'.startsWith('reseller_') && name != 'deposit_paid_minor')
        .join(', ');
    final oldTable = table
        .replaceFirst(RegExp(', "reseller_id"[^,]*'), '')
        .replaceFirst(RegExp(', "reseller_booking_json"[^,]*'), '')
        .replaceFirst(RegExp(', "reseller_booking_code"[^,]*'), '')
        .replaceFirst(RegExp(', "deposit_paid_minor"[^,]*'), '')
        .replaceFirst(RegExp(r', CHECK \(.*reseller_id.*?\)\)'), '')
        .replaceFirst('"shift_id" TEXT NULL', '"shift_id" TEXT NOT NULL')
        .replaceFirst('"orders"', '"orders_v2"');
    expect(oldTable, isNot(contains('reseller_')));
    expect(oldTable, contains('"shift_id" TEXT NOT NULL'));
    for (final statement in <String>[
      'PRAGMA foreign_keys = OFF',
      oldTable,
      'INSERT INTO orders_v2 ($columns) SELECT $columns FROM orders',
      'DROP TABLE orders',
      'ALTER TABLE orders_v2 RENAME TO orders',
      'ALTER TABLE terminal_configs DROP COLUMN booking_hours_json',
      'PRAGMA user_version = 2',
    ]) {
      await old.pragmaDao.executeStatement(statement);
    }
    await old.close();

    final updated = PosDatabase(NativeDatabase(file));
    addTearDown(updated.close);
    final updatedWal = WalDao(updated);
    expect((await updatedWal.getOrderById('POS-1'))?.shiftId, 'shift-1');
    expect(await updatedWal.getLegsForOrder('POS-1'), hasLength(1));
    final reseller = _order('RS-1', resellerId: 'op-cashier');
    await updatedWal.commitOrderAndLegs(
      order: reseller,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[_leg(reseller, PaymentLegState.inFlight)],
    );
    expect(await updated.pragmaDao.selectRows('PRAGMA foreign_key_check'), isEmpty);
  });

  test('reseller orders saved before bookings existed are kept after the update', () async {
    final folder = await Directory.systemTemp.createTemp('pos_migration');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/pos.sqlite');

    final old = PosDatabase(NativeDatabase(file));
    await seedStore(old);
    final order = _order('RS-1', resellerId: 'op-cashier');
    final oldWal = WalDao(old);
    await oldWal.insertOperatorIfAbsent(_cashier);
    await oldWal.commitOrderAndLegs(
      order: order,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[_leg(order, PaymentLegState.paid)],
    );
    for (final statement in <String>[
      'ALTER TABLE orders DROP COLUMN reseller_booking_json',
      'ALTER TABLE orders DROP COLUMN reseller_booking_code',
      'ALTER TABLE orders DROP COLUMN deposit_paid_minor',
      'ALTER TABLE terminal_configs DROP COLUMN booking_hours_json',
      'PRAGMA user_version = 3',
    ]) {
      await old.pragmaDao.executeStatement(statement);
    }
    await old.close();

    final updated = PosDatabase(NativeDatabase(file));
    addTearDown(updated.close);
    final saved = await WalDao(updated).getOrderById('RS-1');
    expect(saved?.resellerId, 'op-cashier');
    expect(saved?.resellerBooking, isNull);
    expect((await WalDao(updated).getTerminalConfig())?.bookingHours, isNull);
    await seedStore(updated);
    expect((await WalDao(updated).getTerminalConfig())?.bookingHours, testBookingHours);
  });

  test('ledger rows are kept, and new ones can have no payment, after the update', () async {
    final folder = await Directory.systemTemp.createTemp('pos_migration');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/pos.sqlite');

    final old = PosDatabase(NativeDatabase(file));
    final oldWal = WalDao(old);
    await seedStore(old);
    await oldWal.insertOperatorIfAbsent(_cashier);
    await oldWal.saveShiftSession(_shift);
    final order = _order('POS-1', shiftId: 'shift-1');
    final leg = _leg(order, PaymentLegState.paid);
    await oldWal.commitOrderAndLegs(
      order: order,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[leg],
    );
    await SinglePaymentCompleter(oldWal).completePaidLeg(leg);
    final saved = await oldWal.getLedgerEntriesForOrder('POS-1');
    expect(saved, isNotEmpty);
    final table = (await old.pragmaDao.selectRows(
      "SELECT sql FROM sqlite_master WHERE name = 'ledger_entries'",
    )).single['sql']!.toString();
    final oldTable = table
        .replaceFirst('"payment_leg_id" TEXT NULL', '"payment_leg_id" TEXT NOT NULL')
        .replaceFirst('"ledger_entries"', '"ledger_old"');
    expect(oldTable, contains('"payment_leg_id" TEXT NOT NULL'));
    for (final statement in <String>[
      'PRAGMA foreign_keys = OFF',
      oldTable,
      'INSERT INTO ledger_old SELECT * FROM ledger_entries',
      'DROP TABLE ledger_entries',
      'ALTER TABLE ledger_old RENAME TO ledger_entries',
      'ALTER TABLE orders DROP COLUMN deposit_paid_minor',
      'PRAGMA user_version = 5',
    ]) {
      await old.pragmaDao.executeStatement(statement);
    }
    await old.close();

    final updated = PosDatabase(NativeDatabase(file));
    addTearDown(updated.close);
    final updatedWal = WalDao(updated);
    expect(await updatedWal.getLedgerEntriesForOrder('POS-1'), saved);
    final credit = _order(
      'POS-2',
      shiftId: 'shift-1',
    ).copyWith(depositPaidMinor: const Money(5000, idr), status: OrderStatus.locked);
    await updatedWal.commitOrderAndLegs(
      order: credit,
      lineItems: const <OrderLineItem>[],
      legs: const <PaymentLeg>[],
    );
    await SinglePaymentCompleter(updatedWal).completeWithNothingDue(credit, paidAtServerMs: 9);
    expect((await updatedWal.getOrderById('POS-2'))?.status, OrderStatus.paid);
    expect(
      (await updatedWal.getLedgerEntriesForOrder('POS-2')).map((entry) => entry.paymentLegId),
      everyElement(isNull),
    );
    expect(await updated.pragmaDao.selectRows('PRAGMA foreign_key_check'), isEmpty);
  });

  test('refunds are kept, and new ones can have no payment, after the update', () async {
    final folder = await Directory.systemTemp.createTemp('pos_migration');
    addTearDown(() => folder.delete(recursive: true));
    final file = File('${folder.path}/pos.sqlite');

    final old = PosDatabase(NativeDatabase(file));
    final oldWal = WalDao(old);
    await seedStore(old);
    await oldWal.insertOperatorIfAbsent(_cashier);
    await oldWal.saveShiftSession(_shift);
    final order = _order('POS-1', shiftId: 'shift-1');
    final leg = _leg(order, PaymentLegState.paid);
    await oldWal.commitOrderAndLegs(
      order: order,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[leg],
    );
    final table = (await old.pragmaDao.selectRows(
      "SELECT sql FROM sqlite_master WHERE name = 'refund_records'",
    )).single['sql']!.toString();
    final oldTable = table
        .replaceFirst('"payment_leg_id" TEXT NULL', '"payment_leg_id" TEXT NOT NULL')
        .replaceFirst('"gateway_refund_ref" TEXT NULL', '"gateway_refund_ref" TEXT NOT NULL');
    expect('NULL'.allMatches(oldTable).length, 'NOT NULL'.allMatches(oldTable).length);
    final oldRefund =
        "INSERT INTO refund_records VALUES ('r-1', 'POS-1', '${leg.id}', 'key-1', 'IDR', 1000, "
        "'${StructuredReasonCode.customerCancellation.wireValue}', '${_cashier.id}', 'ref-1', 5)";
    for (final statement in <String>[
      'DROP TABLE refund_records',
      oldTable,
      oldRefund,
      'PRAGMA user_version = 6',
    ]) {
      await old.pragmaDao.executeStatement(statement);
    }
    await old.close();

    final updated = PosDatabase(NativeDatabase(file));
    addTearDown(updated.close);
    final kept = await updated.select(updated.refundRecords).getSingle();
    expect((kept.id, kept.paymentLegId, kept.gatewayRefundRef), ('r-1', leg.id, 'ref-1'));
    await updated
        .into(updated.refundRecords)
        .insert(
          RefundRecordsCompanion.insert(
            id: 'r-2',
            orderId: 'POS-1',
            idempotencyKey: 'key-2',
            currencyCode: 'IDR',
            amountMinor: 500,
            reasonCode: StructuredReasonCode.customerCancellation,
            authorizedBySupervisorId: _cashier.id,
            createdAtServerMs: 6,
          ),
        );
    expect(await updated.select(updated.refundRecords).get(), hasLength(2));
    expect(await updated.pragmaDao.selectRows('PRAGMA foreign_key_check'), isEmpty);
  });
}
