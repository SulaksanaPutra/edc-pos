import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/cash_rounding_calculator.dart';

import 'support/store_money_fixtures.dart';

TerminalConfig _configWith(StoreMoneySettings settings) => TerminalConfig(
  terminalId: idrTerminalConfig.terminalId,
  branchCode: idrTerminalConfig.branchCode,
  storeName: idrTerminalConfig.storeName,
  registerLabel: idrTerminalConfig.registerLabel,
  defaultFloatMinor: Money(20000, settings.currency),
  moneySettings: settings,
);

const Operator _operator = Operator(
  id: 'op-1',
  displayName: 'Ayu',
  shortName: 'Ayu',
  role: OperatorRole.staff,
  pinHash: 'hash',
);

Order _order(StoreMoneySettings settings) {
  Money money(int minor) => Money(minor, settings.currency);
  return Order(
    id: 'order-1',
    receiptNumber: 'R-1',
    shiftId: 'shift-1',
    operatorId: _operator.id,
    subtotalMinor: money(1000),
    discountMode: DiscountMode.none,
    discountMinor: money(0),
    netTaxableMinor: money(1000),
    tax: settings.tax,
    taxMinor: money(82),
    cashRoundingMinor: money(0),
    mdrMinor: money(0),
    totalMinor: money(1082),
    refundableRemainingMinor: money(1082),
    status: OrderStatus.paid,
    version: 1,
    createdAtServerMs: 1000,
    updatedAtServerMs: 1000,
  );
}

void main() {
  late PosDatabase db;
  late WalDao wal;

  setUp(() {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
  });

  tearDown(() => db.close());

  Future<void> seedPaidOrder(StoreMoneySettings settings) async {
    await seedStore(db, config: _configWith(settings), operators: const <Operator>[_operator]);
    await wal.saveShiftSession(
      ShiftSession(
        id: 'shift-1',
        terminalId: idrTerminalConfig.terminalId,
        batchNumber: 1,
        batchStatus: BatchStatus.open,
        ownerOperatorId: _operator.id,
        activeOperatorId: _operator.id,
        openingFloatMinor: Money.zero(settings.currency),
        status: ShiftStatus.open,
        openedAtServerMs: 1000,
        openedAtMonotonicMs: 1000,
      ),
    );
    await wal.commitOrderAndLegs(order: _order(settings), lineItems: const [], legs: const []);
  }

  for (final settings in const <StoreMoneySettings>[idrStoreMoney, usdStoreMoney, jpyStoreMoney]) {
    final code = settings.currency.code;

    test('$code settings survive the payload round trip', () {
      expect(StoreMoneySettings.fromJson(settings.toJson()), settings);
    });

    test('$code settings, prices and order tax survive storage', () async {
      final item = CatalogItem(
        id: 'item-1',
        sku: 'SKU-1',
        name: 'Coffee',
        categoryId: 'cat-1',
        categoryName: 'Drinks',
        unitPriceMinor: Money(400, settings.currency),
      );
      await seedPaidOrder(settings);
      await wal.insertCatalogItemIfAbsent(item);

      expect((await wal.getTerminalConfig())?.moneySettings, settings);
      expect(await wal.requireMoneySettings(), settings);
      expect(await wal.getActiveCatalogItems(), <CatalogItem>[item]);
      expect(await wal.getOrderById('order-1'), _order(settings));
    });
  }

  for (final (field, value) in <(String, Object?)>[
    ('currency', null),
    ('tax', null),
    ('cashRoundingStepMinor', 0),
    ('quickCashMinor', <Object?>['1000']),
    ('customAmountPresetsMinor', <Object?>[-1]),
    ('offlineMaxSingleTicketMinor', null),
  ]) {
    test('settings with an invalid $field are rejected', () {
      final json = usdStoreMoney.toJson()..[field] = value;
      expect(() => StoreMoneySettings.fromJson(json), throwsFormatException);
    });
  }

  test('money cannot be handled before settings are synced', () async {
    expect(await wal.getTerminalConfig(), isNull);
    await expectLater(wal.requireMoneySettings(), throwsA(isA<StoreNotConfiguredException>()));
  });

  test('currency cannot change once orders exist', () async {
    await seedPaidOrder(usdStoreMoney);
    await expectLater(seedStore(db), throwsA(isA<StoreCurrencyChangedException>()));
    expect((await wal.getTerminalConfig())?.moneySettings.currency, usd);
  });

  test('tax can change without touching past orders', () async {
    await seedPaidOrder(usdStoreMoney);
    final json = usdStoreMoney.toJson()
      ..['tax'] = const TaxRule(label: 'Sales tax', basisPoints: 900).toJson();
    await seedStore(db, config: _configWith(StoreMoneySettings.fromJson(json)));

    expect((await wal.requireMoneySettings()).tax.basisPoints, 900);
    expect((await wal.getOrderById('order-1'))?.tax, usdStoreMoney.tax);
  });

  test('tax labels show the exact rate', () {
    expect(idrStoreMoney.tax.displayLabel, 'PPN 11%');
    expect(usdStoreMoney.tax.displayLabel, 'Sales tax 8.25%');
    expect(const TaxRule(label: 'GST', basisPoints: 550).displayLabel, 'GST 5.5%');
  });

  test('cash suggestions follow the store currency', () {
    const dollars = CashRoundingCalculator(usdStoreMoney);
    expect(dollars.payableMinor(1082), 1080);
    expect(dollars.quickTenderAmounts(1082), <int>[1080, 2000, 5000, 10000]);

    const yen = CashRoundingCalculator(jpyStoreMoney);
    expect(yen.payableMinor(1083), 1083);
    expect(yen.quickTenderAmounts(1083), <int>[1083, 5000, 10000]);
  });
}
