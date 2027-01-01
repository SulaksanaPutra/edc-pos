import 'package:drift/drift.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/exception_status.dart';
import 'package:pos/domain/enums/exception_type.dart';
import 'package:pos/domain/enums/ledger_entry_type.dart';
import 'package:pos/domain/enums/offline_replay_status.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';
import 'package:pos/domain/enums/tender_type.dart';

const List<String> kSchemaTableNames = <String>[
  'currencies',
  'terminal_configs',
  'operators',
  'catalog_categories',
  'catalog_items',
  'shift_sessions',
  'orders',
  'order_line_items',
  'payment_legs',
  'ledger_entries',
  'refund_records',
  'offline_queue_items',
  'exception_events',
  'eod_reconciliations',
];

class WireEnumConverter<T extends Enum> extends TypeConverter<T, String> {
  const WireEnumConverter({required this.fromWire, required this.toWire});

  final T Function(String value) fromWire;
  final String Function(T value) toWire;

  @override
  T fromSql(String fromDb) => fromWire(fromDb);

  @override
  String toSql(T value) => toWire(value);
}

const operatorRoleConverter = WireEnumConverter<OperatorRole>(
  fromWire: OperatorRole.fromWireValue,
  toWire: _operatorRoleWire,
);
const batchStatusConverter = WireEnumConverter<BatchStatus>(
  fromWire: BatchStatus.fromWireValue,
  toWire: _batchStatusWire,
);
const shiftStatusConverter = WireEnumConverter<ShiftStatus>(
  fromWire: ShiftStatus.fromWireValue,
  toWire: _shiftStatusWire,
);
const discountModeConverter = WireEnumConverter<DiscountMode>(
  fromWire: DiscountMode.fromWireValue,
  toWire: _discountModeWire,
);
const orderStatusConverter = WireEnumConverter<OrderStatus>(
  fromWire: OrderStatus.fromWireValue,
  toWire: _orderStatusWire,
);
const tenderTypeConverter = WireEnumConverter<TenderType>(
  fromWire: TenderType.fromWireValue,
  toWire: _tenderTypeWire,
);
const paymentLegStateConverter = WireEnumConverter<PaymentLegState>(
  fromWire: PaymentLegState.fromWireValue,
  toWire: _paymentLegStateWire,
);
const accountCodeConverter = WireEnumConverter<AccountCode>(
  fromWire: AccountCode.fromWireValue,
  toWire: _accountCodeWire,
);
const ledgerEntryTypeConverter = WireEnumConverter<LedgerEntryType>(
  fromWire: LedgerEntryType.fromWireValue,
  toWire: _ledgerEntryTypeWire,
);
const reasonCodeConverter = WireEnumConverter<StructuredReasonCode>(
  fromWire: StructuredReasonCode.fromWireValue,
  toWire: _reasonCodeWire,
);
const offlineReplayStatusConverter = WireEnumConverter<OfflineReplayStatus>(
  fromWire: OfflineReplayStatus.fromWireValue,
  toWire: _offlineReplayStatusWire,
);
const exceptionTypeConverter = WireEnumConverter<ExceptionType>(
  fromWire: ExceptionType.fromWireValue,
  toWire: _exceptionTypeWire,
);
const exceptionStatusConverter = WireEnumConverter<ExceptionStatus>(
  fromWire: ExceptionStatus.fromWireValue,
  toWire: _exceptionStatusWire,
);

String _operatorRoleWire(OperatorRole value) => value.wireValue;
String _batchStatusWire(BatchStatus value) => value.wireValue;
String _shiftStatusWire(ShiftStatus value) => value.wireValue;
String _discountModeWire(DiscountMode value) => value.wireValue;
String _orderStatusWire(OrderStatus value) => value.wireValue;
String _tenderTypeWire(TenderType value) => value.wireValue;
String _paymentLegStateWire(PaymentLegState value) => value.wireValue;
String _accountCodeWire(AccountCode value) => value.wireValue;
String _ledgerEntryTypeWire(LedgerEntryType value) => value.wireValue;
String _reasonCodeWire(StructuredReasonCode value) => value.wireValue;
String _offlineReplayStatusWire(OfflineReplayStatus value) => value.wireValue;
String _exceptionTypeWire(ExceptionType value) => value.wireValue;
String _exceptionStatusWire(ExceptionStatus value) => value.wireValue;

@DataClassName('CurrencyRow')
class Currencies extends Table {
  TextColumn get code => text()();
  TextColumn get symbol => text()();
  IntColumn get decimalDigits => integer()();
  TextColumn get groupSeparator => text()();
  TextColumn get decimalSeparator => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{code};
}

@DataClassName('TerminalConfigRow')
class TerminalConfigs extends Table {
  TextColumn get terminalId => text()();
  TextColumn get storeName => text()();
  TextColumn get branchCode => text()();
  TextColumn get registerLabel => text()();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  TextColumn get moneySettingsJson => text()();
  TextColumn get bookingHoursJson => text().nullable()();
  IntColumn get defaultFloatMinor => integer()();
  BoolColumn get inventoryTrackingEnabled => boolean().withDefault(const Constant<bool>(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{terminalId};
}

@DataClassName('OperatorRow')
class Operators extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get shortName => text()();
  TextColumn get role => text().map(operatorRoleConverter)();
  TextColumn get pinHash => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant<bool>(true))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('CatalogCategoryRow')
class CatalogCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('CatalogItemRow')
class CatalogItems extends Table {
  TextColumn get id => text()();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get categoryId => text()();
  TextColumn get categoryName => text()();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get unitPriceMinor => integer()();
  TextColumn get thumbnailUrl => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant<bool>(true))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('ShiftSessionRow')
class ShiftSessions extends Table {
  TextColumn get id => text()();
  TextColumn get terminalId =>
      text().references(TerminalConfigs, #terminalId, onDelete: KeyAction.restrict)();
  IntColumn get batchNumber => integer()();
  TextColumn get batchStatus => text().map(batchStatusConverter)();
  @ReferenceName('ownedShiftSessions')
  TextColumn get ownerOperatorId =>
      text().references(Operators, #id, onDelete: KeyAction.restrict)();
  @ReferenceName('activeShiftSessions')
  TextColumn get activeOperatorId =>
      text().references(Operators, #id, onDelete: KeyAction.restrict)();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get openingFloatMinor => integer()();
  TextColumn get status => text().map(shiftStatusConverter)();
  IntColumn get openedAtServerMs => integer()();
  IntColumn get openedAtMonotonicMs => integer()();
  IntColumn get closedAtServerMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('OrderRow')
class Orders extends Table {
  TextColumn get id => text()();
  TextColumn get receiptNumber => text()();
  TextColumn get shiftId =>
      text().nullable().references(ShiftSessions, #id, onDelete: KeyAction.restrict)();
  @ReferenceName('resellerOrders')
  TextColumn get resellerId =>
      text().nullable().references(Operators, #id, onDelete: KeyAction.restrict)();
  @ReferenceName('operatedOrders')
  TextColumn get operatorId => text().references(Operators, #id, onDelete: KeyAction.restrict)();
  TextColumn get note => text().nullable()();
  TextColumn get heldCouponJson => text().nullable()();
  TextColumn get heldBookingJson => text().nullable()();
  TextColumn get resellerBookingJson => text().nullable()();
  TextColumn get resellerBookingCode => text().nullable()();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  TextColumn get taxLabel => text()();
  IntColumn get taxBasisPoints => integer()();
  IntColumn get subtotalMinor => integer()();
  TextColumn get discountMode => text().map(discountModeConverter)();
  IntColumn get discountMinor => integer()();
  IntColumn get netTaxableMinor => integer()();
  IntColumn get taxMinor => integer()();
  IntColumn get cashRoundingMinor => integer()();
  IntColumn get mdrMinor => integer()();
  IntColumn get depositPaidMinor => integer().nullable()();
  IntColumn get totalMinor => integer()();
  IntColumn get refundableRemainingMinor => integer()();
  TextColumn get status => text().map(orderStatusConverter)();
  IntColumn get version => integer().withDefault(const Constant<int>(1))();
  IntColumn get createdAtServerMs => integer()();
  IntColumn get updatedAtServerMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};

  @override
  List<String> get customConstraints => const <String>[
    'CHECK ((shift_id IS NULL) <> (reseller_id IS NULL))',
  ];
}

@DataClassName('OrderLineItemRow')
class OrderLineItems extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  TextColumn get catalogItemId =>
      text().nullable().references(CatalogItems, #id, onDelete: KeyAction.setNull)();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get unitPriceMinor => integer()();
  IntColumn get quantity => integer()();
  IntColumn get lineTotalMinor => integer()();
  TextColumn get customNote => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('PaymentLegRow')
class PaymentLegs extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  IntColumn get legIndex => integer()();
  TextColumn get idempotencyKey => text().customConstraint('NOT NULL UNIQUE')();
  TextColumn get tenderType => text().map(tenderTypeConverter)();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get amountMinor => integer()();
  IntColumn get cashTenderedMinor => integer().nullable()();
  IntColumn get cashChangeMinor => integer().nullable()();
  TextColumn get fsmState => text().map(paymentLegStateConverter)();
  IntColumn get fsmRank => integer()();
  IntColumn get serverEventSeq => integer().withDefault(const Constant<int>(0))();
  TextColumn get edcReference => text().nullable()();
  TextColumn get approvalCode => text().nullable()();
  TextColumn get maskedPan => text().nullable()();
  TextColumn get cardTokenHash => text().nullable()();
  TextColumn get gatewayIntentId => text().nullable()();
  TextColumn get batchId => text().nullable()();
  IntColumn get printCount => integer().withDefault(const Constant<int>(0))();
  IntColumn get expiresAtMonotonicMs => integer().nullable()();
  IntColumn get createdAtServerMs => integer()();
  IntColumn get updatedAtServerMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('LedgerEntryRow')
class LedgerEntries extends Table {
  TextColumn get id => text()();
  TextColumn get journalBatchId => text()();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  TextColumn get paymentLegId =>
      text().nullable().references(PaymentLegs, #id, onDelete: KeyAction.restrict)();
  TextColumn get accountCode => text().map(accountCodeConverter)();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get debitMinor => integer()();
  IntColumn get creditMinor => integer()();
  TextColumn get entryType => text().map(ledgerEntryTypeConverter)();
  TextColumn get entryHash => text()();
  IntColumn get createdAtServerMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('RefundRecordRow')
class RefundRecords extends Table {
  TextColumn get id => text()();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  TextColumn get paymentLegId =>
      text().nullable().references(PaymentLegs, #id, onDelete: KeyAction.restrict)();
  TextColumn get idempotencyKey => text().customConstraint('NOT NULL UNIQUE')();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get amountMinor => integer()();
  TextColumn get reasonCode => text().map(reasonCodeConverter)();
  TextColumn get authorizedBySupervisorId =>
      text().references(Operators, #id, onDelete: KeyAction.restrict)();
  TextColumn get gatewayRefundRef => text().nullable()();
  IntColumn get createdAtServerMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('OfflineQueueItemRow')
class OfflineQueueItems extends Table {
  TextColumn get id => text()();
  TextColumn get paymentLegId => text().references(PaymentLegs, #id, onDelete: KeyAction.cascade)();
  TextColumn get payloadJson => text()();
  TextColumn get maskedCardHash => text().nullable()();
  IntColumn get queuedAtMonotonicMs => integer()();
  IntColumn get ttlMs => integer()();
  IntColumn get retryCount => integer().withDefault(const Constant<int>(0))();
  TextColumn get replayStatus => text().map(offlineReplayStatusConverter)();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('ExceptionEventRow')
class ExceptionEvents extends Table {
  TextColumn get id => text()();
  TextColumn get type => text().map(exceptionTypeConverter)();
  TextColumn get orderId =>
      text().nullable().references(Orders, #id, onDelete: KeyAction.setNull)();
  TextColumn get paymentLegId =>
      text().nullable().references(PaymentLegs, #id, onDelete: KeyAction.setNull)();
  TextColumn get gatewayRef => text()();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get amountMinor => integer()();
  IntColumn get latencyDeltaMs => integer().nullable()();
  TextColumn get status => text().map(exceptionStatusConverter)();
  TextColumn get reasonCode => text().nullable().map(reasonCodeConverter)();
  TextColumn get resolvedBySupervisorId => text().nullable()();
  IntColumn get createdAtServerMs => integer()();
  IntColumn get resolvedAtServerMs => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

@DataClassName('EodReconciliationRow')
class EodReconciliations extends Table {
  TextColumn get id => text()();
  TextColumn get shiftId => text().references(ShiftSessions, #id, onDelete: KeyAction.restrict)();
  IntColumn get batchNumber => integer()();
  TextColumn get currencyCode =>
      text().references(Currencies, #code, onDelete: KeyAction.restrict)();
  IntColumn get cardWalTotalMinor => integer()();
  IntColumn get cardEdcTotalMinor => integer()();
  IntColumn get cardAcquirerTotalMinor => integer()();
  IntColumn get cardVarianceMinor => integer()();
  IntColumn get qrisWalletWalTotalMinor => integer()();
  IntColumn get qrisWalletAcquirerTotalMinor => integer()();
  IntColumn get qrisWalletVarianceMinor => integer()();
  IntColumn get expectedCashMinor => integer()();
  IntColumn get countedCashMinor => integer()();
  IntColumn get cashVarianceMinor => integer()();
  TextColumn get overrideReasonCode => text().nullable().map(reasonCodeConverter)();
  TextColumn get approvedBySupervisorId => text().nullable()();
  TextColumn get auditPackHash => text()();
  IntColumn get closedAtServerMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
