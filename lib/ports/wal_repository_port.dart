import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/eod_reconciliation.dart';
import 'package:pos/domain/entities/exception_event.dart';
import 'package:pos/domain/entities/ledger_entry.dart';
import 'package:pos/domain/entities/offline_queue_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/order_void.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/value_objects/money.dart';

class OfflineCapSnapshot {
  const OfflineCapSnapshot({
    required this.queuedCount,
    required this.cumulativeExposureMinor,
    required this.cardAttemptsLastHour,
  });

  final int queuedCount;
  final Money cumulativeExposureMinor;
  final int cardAttemptsLastHour;
}

abstract interface class WalRepositoryPort {
  Future<TerminalConfig?> getTerminalConfig();
  Future<List<Operator>> getActiveOperators();
  Future<List<CatalogItem>> getActiveCatalogItems();
  Future<List<CatalogItemCategory>> getActiveCatalogCategories();
  Future<ShiftSession?> getActiveShift();
  Future<int> getNextBatchNumber();
  Future<void> saveShiftSession(ShiftSession shift);
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  });
  Future<void> markOrderPaid(Order order);
  Future<void> cancelLockedOrder(Order order);
  Future<List<String>> getOpenSplitOrderIds();
  Future<Order?> getOrderById(String orderId);
  Future<List<Order>> getHeldOrders(String shiftId);
  Future<List<Order>> getCompletedOrders(String shiftId);
  Future<List<PaymentLeg>> getLegsForOrder(String orderId);
  Future<List<PaymentLeg>> getPaidLegsInBatch(int batchNumber);
  Future<List<PaymentLeg>> getUnresolvedLegs();
  Future<void> updatePaymentLeg(PaymentLeg leg);
  Future<void> appendLedgerBatch(List<LedgerEntry> entries);
  Future<List<LedgerEntry>> getLedgerEntriesForOrder(String orderId);
  Future<void> applyRefundWithOcc({required RefundRecord refund, required int expectedVersion});
  Future<void> commitReversalRequest({
    required ExceptionEvent request,
    required int expectedVersion,
  });
  Future<void> applyVoidWithOcc({required OrderVoid orderVoid, required int expectedVersion});
  Future<void> enqueueOfflineItem(OfflineQueueItem item);
  Future<List<OfflineQueueItem>> getOfflineQueue();
  Future<OfflineCapSnapshot> getOfflineCapSnapshot({
    required String? maskedCardHash,
    required int nowMonotonicMs,
  });
  Future<void> saveExceptionEvent(ExceptionEvent event);
  Future<List<ExceptionEvent>> getOpenExceptions();
  Future<void> saveEodReconciliation(EodReconciliation reconciliation);
  Future<void> settleShift({
    required ShiftSession shift,
    required EodReconciliation reconciliation,
  });
  Future<EodReconciliation?> getLatestEodReconciliation();
  Future<void> checkpointWalTruncate();
}
