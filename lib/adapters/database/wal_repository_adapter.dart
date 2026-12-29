import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/ports/wal_repository_port.dart';

class WalRepositoryImpl implements WalRepositoryPort {
  WalRepositoryImpl(this._database) : _dao = WalDao(_database);

  final PosDatabase _database;
  final WalDao _dao;

  WalDao get dao => _dao;

  @override
  Future<TerminalConfig?> getTerminalConfig() => _dao.getTerminalConfig();

  @override
  Future<List<Operator>> getActiveOperators() => _dao.getActiveOperators();

  @override
  Future<List<CatalogItem>> getActiveCatalogItems() => _dao.getActiveCatalogItems();

  @override
  Future<List<CatalogItemCategory>> getActiveCatalogCategories() =>
      _dao.getActiveCatalogCategories();

  @override
  Future<ShiftSession?> getActiveShift() => _dao.getActiveShift();

  @override
  Future<void> saveShiftSession(ShiftSession shift) => _dao.saveShiftSession(shift);

  @override
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) => _dao.commitOrderAndLegs(order: order, lineItems: lineItems, legs: legs);

  @override
  Future<Order?> getOrderById(String orderId) => _dao.getOrderById(orderId);

  @override
  Future<List<Order>> getHeldOrders(String shiftId) => _dao.getHeldOrders(shiftId);

  @override
  Future<List<PaymentLeg>> getLegsForOrder(String orderId) => _dao.getLegsForOrder(orderId);

  @override
  Future<List<PaymentLeg>> getUnresolvedLegs() => _dao.getUnresolvedLegs();

  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) => _dao.updatePaymentLeg(leg);

  @override
  Future<void> appendLedgerBatch(List<LedgerEntry> entries) => _dao.appendLedgerBatch(entries);

  @override
  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId) =>
      _dao.getLedgerEntriesForOrder(orderId);

  @override
  Future<void> applyRefundWithOcc({
    required RefundRecord refund,
    required int expectedVersion,
    required List<LedgerEntry> ledgerEntries,
  }) => _dao.applyRefundWithOcc(
    refund: refund,
    expectedVersion: expectedVersion,
    ledgerEntries: ledgerEntries,
  );

  @override
  Future<void> enqueueOfflineItem(OfflineQueueItem item) => _dao.enqueueOfflineItem(item);

  @override
  Future<List<OfflineQueueItem>> getOfflineQueue() => _dao.getOfflineQueue();

  @override
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  }) => _dao.getOfflineCapSnapshot(maskedCardHash: maskedCardHash, nowMonotonicMs: nowMonotonicMs);

  @override
  Future<void> saveExceptionEvent(ExceptionEvent event) => _dao.saveExceptionEvent(event);

  @override
  Future<List<ExceptionEvent>> getOpenExceptions() => _dao.getOpenExceptions();

  @override
  Future<void> saveEodReconciliation(EodReconciliation reconciliation) =>
      _dao.saveEodReconciliation(reconciliation);

  @override
  Future<EodReconciliation?> getLatestEodReconciliation() => _dao.getLatestEodReconciliation();

  @override
  Future<void> checkpointWalTruncate() => _database.checkpointWalTruncate();
}
