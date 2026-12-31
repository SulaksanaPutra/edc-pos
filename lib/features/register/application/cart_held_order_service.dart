import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/features/register/application/cart_order_builder.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/ports/held_order_repository_port.dart';

final class CartHeldOrderService {
  CartHeldOrderService({required HeldOrderRepositoryPort repository, required this.builder})
    : _repo = repository;

  final HeldOrderRepositoryPort _repo;
  final CartOrderBuilder builder;
  String? _lastSequenceDate;
  int _lastSequence = 0;

  int nextSequence(int nowMs, List<Order> existingHeldOrders) {
    final next = CartOrderBuilder.computeNextHeldSequence(
      nowMs: nowMs,
      existingHeldOrders: existingHeldOrders,
      lastSequenceDate: _lastSequenceDate,
      lastSequence: _lastSequence,
    );
    _lastSequenceDate = CartOrderBuilder.formatHeldOrderDatePrefix(epochMs: nowMs);
    _lastSequence = next;
    return next;
  }

  Future<(List<Order>, Map<String, List<OrderLineItem>>)> loadSnapshot(String shiftId) async {
    final orders = await _repo.getHeldOrders(shiftId);
    final itemsByOrder = <String, List<OrderLineItem>>{};
    for (final order in orders) {
      itemsByOrder[order.id] = await _repo.getLineItemsForOrder(order.id);
    }
    return (orders, itemsByOrder);
  }

  Future<String> parkOrder({
    required DiscountMode discountMode,
    required OrderPricingBreakdown pricing,
    required List<CartLineItem> items,
    required List<Order> existingHeldOrders,
    required int nowMs,
    String? note,
    String? orderNumber,
  }) async {
    final draftOrder = builder.buildHeldOrder(
      discountMode: discountMode,
      pricing: pricing,
      note: note,
      receiptNumber: orderNumber,
      nowMs: nowMs,
      sequence: nextSequence(nowMs, existingHeldOrders),
    );
    final draftLineItems = builder.toOrderLineItems(
      draftOrder.id,
      items,
      pricing.totalMinor.currency,
    );
    await _repo.parkHeldOrder(order: draftOrder, lineItems: draftLineItems);
    return draftOrder.id;
  }

  Future<(HeldOrderSnapshot?, String?)> resumeOrder({
    required String heldOrderId,
    required CartState state,
    required int nowMs,
  }) async {
    Order? parkOrder;
    List<OrderLineItem>? parkLineItems;
    if (state.items.isNotEmpty) {
      parkOrder = builder.buildHeldOrder(
        discountMode: state.discountMode,
        pricing: state.pricing,
        note: 'Auto-parked on resume',
        nowMs: nowMs,
        sequence: nextSequence(nowMs, state.heldOrders),
      );
      parkLineItems = builder.toOrderLineItems(
        parkOrder.id,
        state.items,
        state.pricing.totalMinor.currency,
      );
    }
    final snapshot = await _repo.resumeHeldOrder(
      heldOrderId: heldOrderId,
      nowServerMs: nowMs,
      parkCurrentOrder: parkOrder,
      parkCurrentLineItems: parkLineItems,
    );
    return (snapshot, parkOrder?.id);
  }

  Future<bool> discardOrder({required String orderId, required int nowMs}) {
    return _repo.discardHeldOrder(orderId: orderId, nowServerMs: nowMs);
  }

  Stream<int> watchCount(String shiftId) => _repo.watchHeldOrdersCount(shiftId);
}
