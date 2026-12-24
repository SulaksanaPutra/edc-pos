import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:meta/meta.dart';

/// Immutable snapshot of a parked order and its associated line items.
@immutable
class HeldOrderSnapshot {
  const HeldOrderSnapshot({required this.order, required this.lineItems});

  final Order order;
  final List<OrderLineItem> lineItems;
}

/// Port boundary for persisting, watching, resuming, and discarding held orders.
abstract interface class HeldOrderRepositoryPort {
  Future<void> parkHeldOrder({required Order order, required List<OrderLineItem> lineItems});

  Future<List<Order>> getHeldOrders(String shiftId);

  Future<int> getHeldOrdersCount(String shiftId);

  Stream<int> watchHeldOrdersCount(String shiftId);

  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId);

  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  });

  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs});
}
