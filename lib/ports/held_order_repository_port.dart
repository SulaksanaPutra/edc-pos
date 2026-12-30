import 'package:meta/meta.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';

@immutable
class HeldOrderSnapshot {
  const HeldOrderSnapshot({required this.order, required this.lineItems});

  final Order order;
  final List<OrderLineItem> lineItems;
}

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

  Future<void> dispose();
}
