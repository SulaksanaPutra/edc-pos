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

class TerminalConfigs extends Table {
  TextColumn get terminalId => text()();
  TextColumn get storeName => text()();
  TextColumn get branchCode => text()();
  TextColumn get registerLabel => text()();
  Int64Column get defaultFloatMinor => int64()();
  BoolColumn get inventoryTrackingEnabled => boolean().withDefault(const Constant<bool>(false))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{terminalId};
}

class Operators extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get displayName => text()();
  TextColumn get shortName => text()();
  TextColumn get role => textEnum<OperatorRole>()();
  TextColumn get pinHash => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant<bool>(true))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class CatalogCategories extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class CatalogItems extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  TextColumn get categoryId => text()();
  TextColumn get categoryName => text()();
  Int64Column get unitPriceMinor => int64()();
  TextColumn get thumbnailUrl => text().nullable()();
  IntColumn get stockCount => integer().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant<bool>(true))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class ShiftSessions extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get terminalId =>
      text().references(TerminalConfigs, #terminalId, onDelete: KeyAction.restrict)();
  IntColumn get batchNumber => integer()();
  TextColumn get batchStatus => textEnum<BatchStatus>()();
  TextColumn get ownerOperatorId =>
      text().references(Operators, #id, onDelete: KeyAction.restrict)();
  TextColumn get activeOperatorId =>
      text().references(Operators, #id, onDelete: KeyAction.restrict)();
  Int64Column get openingFloatMinor => int64()();
  TextColumn get status => textEnum<ShiftStatus>()();
  Int64Column get openedAtServerMs => int64()();
  Int64Column get openedAtMonotonicMs => int64()();
  Int64Column get closedAtServerMs => int64().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class Orders extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get receiptNumber => text()();
  TextColumn get shiftId => text().references(ShiftSessions, #id, onDelete: KeyAction.restrict)();
  TextColumn get operatorId => text().references(Operators, #id, onDelete: KeyAction.restrict)();
  TextColumn get note => text().nullable()();
  Int64Column get subtotalMinor => int64()();
  TextColumn get discountMode => textEnum<DiscountMode>()();
  Int64Column get discountMinor => int64()();
  Int64Column get netTaxableMinor => int64()();
  Int64Column get taxMinor => int64()();
  Int64Column get cashRoundingMinor => int64()();
  Int64Column get mdrMinor => int64()();
  Int64Column get totalMinor => int64()();
  Int64Column get refundableRemainingMinor => int64()();
  TextColumn get status => textEnum<OrderStatus>()();
  IntColumn get version => integer().withDefault(const Constant<int>(1))();
  Int64Column get createdAtServerMs => int64()();
  Int64Column get updatedAtServerMs => int64()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class OrderLineItems extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  TextColumn get catalogItemId =>
      text().nullable().references(CatalogItems, #id, onDelete: KeyAction.setNull)();
  TextColumn get sku => text()();
  TextColumn get name => text()();
  Int64Column get unitPriceMinor => int64()();
  IntColumn get quantity => integer()();
  Int64Column get lineTotalMinor => int64()();
  TextColumn get customNote => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class PaymentLegs extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  IntColumn get legIndex => integer()();
  TextColumn get idempotencyKey => text().customConstraint('NOT NULL UNIQUE')();
  TextColumn get tenderType => textEnum<TenderType>()();
  Int64Column get amountMinor => int64()();
  Int64Column get cashTenderedMinor => int64().nullable()();
  Int64Column get cashChangeMinor => int64().nullable()();
  TextColumn get fsmState => textEnum<PaymentLegState>()();
  IntColumn get fsmRank => integer()();
  IntColumn get serverEventSeq => integer().withDefault(const Constant<int>(0))();
  TextColumn get edcReference => text().nullable()();
  TextColumn get approvalCode => text().nullable()();
  TextColumn get maskedPan => text().nullable()();
  TextColumn get cardTokenHash => text().nullable()();
  TextColumn get gatewayIntentId => text().nullable()();
  TextColumn get batchId => text().nullable()();
  IntColumn get printCount => integer().withDefault(const Constant<int>(0))();
  Int64Column get expiresAtMonotonicMs => int64().nullable()();
  Int64Column get createdAtServerMs => int64()();
  Int64Column get updatedAtServerMs => int64()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class LedgerEntries extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get journalBatchId => text().withLength(min: 36, max: 36)();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  TextColumn get paymentLegId =>
      text().references(PaymentLegs, #id, onDelete: KeyAction.restrict)();
  TextColumn get accountCode => textEnum<AccountCode>()();
  Int64Column get debitMinor => int64()();
  Int64Column get creditMinor => int64()();
  TextColumn get entryType => textEnum<LedgerEntryType>()();
  TextColumn get entryHash => text()();
  Int64Column get createdAtServerMs => int64()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class RefundRecords extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get orderId => text().references(Orders, #id, onDelete: KeyAction.restrict)();
  TextColumn get paymentLegId =>
      text().references(PaymentLegs, #id, onDelete: KeyAction.restrict)();
  TextColumn get idempotencyKey => text().customConstraint('NOT NULL UNIQUE')();
  Int64Column get amountMinor => int64()();
  TextColumn get reasonCode => textEnum<StructuredReasonCode>()();
  TextColumn get authorizedBySupervisorId =>
      text().references(Operators, #id, onDelete: KeyAction.restrict)();
  TextColumn get gatewayRefundRef => text()();
  Int64Column get createdAtServerMs => int64()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class OfflineQueueItems extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get paymentLegId => text().references(PaymentLegs, #id, onDelete: KeyAction.cascade)();
  TextColumn get payloadJson => text()();
  TextColumn get maskedCardHash => text().nullable()();
  Int64Column get queuedAtMonotonicMs => int64()();
  Int64Column get ttlMs => int64()();
  IntColumn get retryCount => integer().withDefault(const Constant<int>(0))();
  TextColumn get replayStatus => textEnum<OfflineReplayStatus>()();
  TextColumn get lastError => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class ExceptionEvents extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get type => textEnum<ExceptionType>()();
  TextColumn get orderId =>
      text().nullable().references(Orders, #id, onDelete: KeyAction.setNull)();
  TextColumn get paymentLegId =>
      text().nullable().references(PaymentLegs, #id, onDelete: KeyAction.setNull)();
  TextColumn get gatewayRef => text()();
  Int64Column get amountMinor => int64()();
  Int64Column get latencyDeltaMs => int64().nullable()();
  TextColumn get status => textEnum<ExceptionStatus>()();
  TextColumn get reasonCode => textEnum<StructuredReasonCode>().nullable()();
  TextColumn get resolvedBySupervisorId => text().nullable()();
  Int64Column get createdAtServerMs => int64()();
  Int64Column get resolvedAtServerMs => int64().nullable()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

class EodReconciliations extends Table {
  TextColumn get id => text().withLength(min: 36, max: 36)();
  TextColumn get shiftId => text().references(ShiftSessions, #id, onDelete: KeyAction.restrict)();
  IntColumn get batchNumber => integer()();
  Int64Column get cardWalTotalMinor => int64()();
  Int64Column get cardEdcTotalMinor => int64()();
  Int64Column get cardAcquirerTotalMinor => int64()();
  Int64Column get cardVarianceMinor => int64()();
  Int64Column get qrisWalletWalTotalMinor => int64()();
  Int64Column get qrisWalletAcquirerTotalMinor => int64()();
  Int64Column get qrisWalletVarianceMinor => int64()();
  Int64Column get expectedCashMinor => int64()();
  Int64Column get countedCashMinor => int64()();
  Int64Column get cashVarianceMinor => int64()();
  TextColumn get overrideReasonCode => textEnum<StructuredReasonCode>().nullable()();
  TextColumn get approvedBySupervisorId => text().nullable()();
  TextColumn get auditPackHash => text()();
  Int64Column get closedAtServerMs => int64()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}
