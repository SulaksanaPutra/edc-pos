import 'package:flutter/widgets.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/master_data_dao.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/domain/entities/booking_hours.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/entities/tax_rule.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/store_settings_port.dart';

const Currency idr = Currency(
  code: 'IDR',
  symbol: 'Rp',
  decimalDigits: 0,
  groupSeparator: '.',
  decimalSeparator: ',',
);

const Currency usd = Currency(
  code: 'USD',
  symbol: r'$',
  decimalDigits: 2,
  groupSeparator: ',',
  decimalSeparator: '.',
);

const Currency jpy = Currency(
  code: 'JPY',
  symbol: '¥',
  decimalDigits: 0,
  groupSeparator: ',',
  decimalSeparator: '.',
);

const Money zeroIdr = Money(0, idr);

const TaxRule idrTax = TaxRule(label: 'PPN', basisPoints: 1100);

const StoreMoneySettings idrStoreMoney = StoreMoneySettings(
  currency: idr,
  tax: idrTax,
  cashRoundingStep: Money(50, idr),
  quickCash: <Money>[Money(50000, idr), Money(100000, idr), Money(200000, idr)],
  customAmountPresets: <Money>[
    Money(5000, idr),
    Money(10000, idr),
    Money(25000, idr),
    Money(50000, idr),
  ],
  offlineMaxSingleTicket: Money(500000, idr),
  offlineMaxCumulativeExposure: Money(2000000, idr),
);

const StoreMoneySettings usdStoreMoney = StoreMoneySettings(
  currency: usd,
  tax: TaxRule(label: 'Sales tax', basisPoints: 825),
  cashRoundingStep: Money(5, usd),
  quickCash: <Money>[Money(1000, usd), Money(2000, usd), Money(5000, usd), Money(10000, usd)],
  customAmountPresets: <Money>[
    Money(100, usd),
    Money(500, usd),
    Money(1000, usd),
    Money(2000, usd),
  ],
  offlineMaxSingleTicket: Money(5000, usd),
  offlineMaxCumulativeExposure: Money(20000, usd),
);

const StoreMoneySettings jpyStoreMoney = StoreMoneySettings(
  currency: jpy,
  tax: TaxRule(label: 'Consumption tax', basisPoints: 1000),
  cashRoundingStep: Money(1, jpy),
  quickCash: <Money>[Money(1000, jpy), Money(5000, jpy), Money(10000, jpy)],
  customAmountPresets: <Money>[Money(100, jpy), Money(500, jpy), Money(1000, jpy)],
  offlineMaxSingleTicket: Money(5000, jpy),
  offlineMaxCumulativeExposure: Money(20000, jpy),
);

const BookingHours testBookingHours = BookingHours(
  opensAtMinute: 480,
  closesAtMinute: 1440,
  slotMinutes: 15,
);

const TerminalConfig idrTerminalConfig = TerminalConfig(
  terminalId: 'TERM-TEST-01',
  branchCode: 'BR-01',
  storeName: 'Test Store',
  registerLabel: 'Register 1',
  defaultFloatMinor: Money(1500000, idr),
  moneySettings: idrStoreMoney,
  bookingHours: testBookingHours,
);

Future<void> seedStore(
  PosDatabase database, {
  TerminalConfig config = idrTerminalConfig,
  List<CatalogItem> catalogItems = const <CatalogItem>[],
  List<Operator> operators = const <Operator>[],
}) => MasterDataDao(
  database,
).upsertMasterData(config: config, catalogItems: catalogItems, operators: operators);

final class FixedStoreSettings implements StoreSettingsPort {
  const FixedStoreSettings([this.settings = idrStoreMoney]);

  final StoreMoneySettings settings;

  @override
  Future<StoreMoneySettings> requireMoneySettings() async => settings;
}

Widget idrMoneyBuilder(BuildContext context, Widget? child) =>
    StoreMoneyScope(settings: idrStoreMoney, child: child ?? const SizedBox.shrink());

Widget usdMoneyBuilder(BuildContext context, Widget? child) =>
    StoreMoneyScope(settings: usdStoreMoney, child: child ?? const SizedBox.shrink());
