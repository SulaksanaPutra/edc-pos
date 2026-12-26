import 'package:aegistill_mpos/adapters/database/app_database.dart';
import 'package:aegistill_mpos/adapters/database/daos/wal_dao.dart';
import 'package:aegistill_mpos/domain/entities/catalog_item.dart';
import 'package:aegistill_mpos/domain/entities/eod_reconciliation.dart';
import 'package:aegistill_mpos/domain/entities/exception_event.dart';
import 'package:aegistill_mpos/domain/entities/ledger_entry.dart';
import 'package:aegistill_mpos/domain/entities/offline_queue_item.dart';
import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/entities/refund_record.dart';
import 'package:aegistill_mpos/domain/entities/shift_session.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';
import 'package:aegistill_mpos/ports/wal_repository_port.dart';

/// Concrete [WalRepositoryPort] delegating all SQLCipher WAL queries strictly
/// to [WalDao] inside `lib/adapters/database/daos/` (DB-04).
class WalRepositoryImpl implements WalRepositoryPort {
  WalRepositoryImpl(this._database) : _dao = WalDao(_database);

  final AegisDatabase _database;
  final WalDao _dao;

  /// Exposes [WalDao] for idempotent seeding and offline cap pre-checks.
  WalDao get dao => _dao;

  @override
  Future<TerminalConfig?> getTerminalConfig() => _dao.getTerminalConfig();

  @override
  Future<List<Operator>> getActiveOperators() => _dao.getActiveOperators();

  @override
  Future<List<CatalogItem>> getActiveCatalogItems() => _dao.getActiveCatalogItems();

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
  Future<void> checkpointWalTruncate() => _database.checkpointWalTruncate();
}
