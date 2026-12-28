import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:uuid/uuid.dart';

final class CartOrderBuilder {
  const CartOrderBuilder({required this.uuid, required this.shiftId, required this.operatorId});

  final Uuid uuid;
  final String shiftId;
  final String operatorId;

  OrderPricingBreakdown calculatePricing({
    required List<CartLineItem> items,
    required DiscountMode discountMode,
    required int mdrBasisPoints,
  }) {
    final subtotalMinor = items.fold<int>(0, (sum, item) => sum + item.lineTotalMinor);
    return OrderPricingCalculator.calculate(
      subtotalMinor: subtotalMinor,
      discountMode: discountMode,
      hasCashTender: false,
      mdrBasisPoints: mdrBasisPoints,
    );
  }

  static String formatHeldOrderDatePrefix({required int epochMs, Duration? offsetOverride}) {
    final dt = offsetOverride != null
        ? DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).add(offsetOverride)
        : DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).toLocal();
    final yyyy = dt.year.toString().padLeft(4, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    return '$yyyy$mm$dd';
  }

  static String formatHeldOrderId({
    required int epochMs,
    required int sequence,
    Duration? offsetOverride,
  }) {
    final prefix = formatHeldOrderDatePrefix(epochMs: epochMs, offsetOverride: offsetOverride);
    final seq = sequence.toString().padLeft(3, '0');
    return '$prefix$seq';
  }

  Order buildHeldOrder({
    required DiscountMode discountMode,
    required OrderPricingBreakdown pricing,
    required int nowMs,
    int sequence = 1,
    Duration? offsetOverride,
    String? receiptNumber,
    String? note,
  }) {
    final orderId = uuid.v7();
    final trimmed = note?.trim();
    final normalizedReceiptNumber = receiptNumber?.replaceFirst(RegExp('^#'), '').trim();
    return Order(
      id: orderId,
      receiptNumber: (normalizedReceiptNumber != null && normalizedReceiptNumber.isNotEmpty)
          ? normalizedReceiptNumber
          : formatHeldOrderId(epochMs: nowMs, sequence: sequence, offsetOverride: offsetOverride),
      shiftId: shiftId,
      operatorId: operatorId,
      note: (trimmed == null || trimmed.isEmpty) ? 'Held Order' : trimmed,
      subtotalMinor: pricing.subtotalMinor,
      discountMode: discountMode,
      discountMinor: pricing.discountMinor,
      netTaxableMinor: pricing.netTaxableMinor,
      taxMinor: pricing.taxMinor,
      cashRoundingMinor: 0,
      mdrMinor: pricing.mdrMinor,
      totalMinor: pricing.totalMinor,
      refundableRemainingMinor: 0,
      status: OrderStatus.draft,
      version: 1,
      createdAtServerMs: nowMs,
      updatedAtServerMs: nowMs,
    );
  }

  List<OrderLineItem> toOrderLineItems(String orderId, List<CartLineItem> items) {
    return items
        .map(
          (line) => OrderLineItem(
            id: uuid.v7(),
            orderId: orderId,
            catalogItemId: line.catalogItemId,
            sku: line.sku,
            name: line.name,
            unitPriceMinor: line.unitPriceMinor,
            quantity: line.quantity,
            lineTotalMinor: line.lineTotalMinor,
            customNote: line.customNote,
          ),
        )
        .toList(growable: false);
  }

  List<CartLineItem> toCartLineItems(List<OrderLineItem> rows) {
    return rows
        .map(
          (row) => CartLineItem(
            id: row.id,
            catalogItemId: row.catalogItemId,
            sku: row.sku,
            name: row.name,
            unitPriceMinor: row.unitPriceMinor,
            quantity: row.quantity,
            customNote: row.customNote,
          ),
        )
        .toList(growable: false);
  }

  static int computeNextHeldSequence({
    required int nowMs,
    required List<Order> existingHeldOrders,
    required String? lastSequenceDate,
    required int lastSequence,
  }) {
    final datePrefix = formatHeldOrderDatePrefix(epochMs: nowMs);
    var maxSeq = lastSequenceDate == datePrefix ? lastSequence : 0;
    for (final order in existingHeldOrders) {
      final cleaned = order.receiptNumber.replaceFirst(RegExp('^#'), '');
      if (cleaned.startsWith(datePrefix) && cleaned.length > datePrefix.length) {
        final parsed = int.tryParse(cleaned.substring(datePrefix.length));
        if (parsed != null && parsed > maxSeq) maxSeq = parsed;
      }
    }
    return maxSeq + 1;
  }
}
