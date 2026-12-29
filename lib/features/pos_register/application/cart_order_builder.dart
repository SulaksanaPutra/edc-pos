import 'package:pos/domain/entities/applied_coupon.dart';
import 'package:pos/domain/entities/booking.dart';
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

  CartLineItem buildBookingLineItem(Booking booking) {
    final note = booking.notes?.trim();
    return CartLineItem(
      id: uuid.v7(),
      sku: booking.bookingCode,
      name: 'Booking ${booking.bookingCode} (${booking.guestName})',
      unitPriceMinor: booking.remainingBalanceMinor,
      quantity: 1,
      customNote: (note != null && note.isNotEmpty) ? note : booking.scheduledTimeLabel,
    );
  }

  CartLineItem buildCustomLineItem({
    required int unitPriceMinor,
    required String name,
    String? customNote,
  }) {
    final trimmedNote = customNote?.trim();
    return CartLineItem(
      id: uuid.v7(),
      sku: 'CUSTOM',
      name: name.trim().isEmpty ? 'Custom Amount' : name.trim(),
      unitPriceMinor: unitPriceMinor,
      quantity: 1,
      customNote: (trimmedNote == null || trimmedNote.isEmpty) ? null : trimmedNote,
    );
  }

  OrderPricingBreakdown calculatePricing({
    required List<CartLineItem> items,
    required DiscountMode discountMode,
    required int mdrBasisPoints,
    AppliedCoupon? appliedCoupon,
  }) {
    final subtotalMinor = items.fold<int>(0, (sum, item) => sum + item.lineTotalMinor);
    return OrderPricingCalculator.calculate(
      subtotalMinor: subtotalMinor,
      discountMode: discountMode,
      hasCashTender: false,
      mdrBasisPoints: mdrBasisPoints,
      appliedCoupon: appliedCoupon,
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

  List<CartLineItem> addCatalogItem(
    List<CartLineItem> current,
    String sku,
    String name,
    String catalogItemId,
    int unitPriceMinor,
  ) {
    final existingIndex = current.indexWhere(
      (line) => line.sku == sku && line.catalogItemId == catalogItemId,
    );
    final updated = List<CartLineItem>.of(current);
    if (existingIndex >= 0) {
      final existing = updated[existingIndex];
      updated[existingIndex] = existing.copyWith(quantity: existing.quantity + 1);
    } else {
      updated.add(
        CartLineItem(
          id: uuid.v7(),
          catalogItemId: catalogItemId,
          sku: sku,
          name: name,
          unitPriceMinor: unitPriceMinor,
          quantity: 1,
        ),
      );
    }
    return updated;
  }

  List<CartLineItem> incrementLineItem(List<CartLineItem> current, String lineItemId) {
    final index = current.indexWhere((line) => line.id == lineItemId);
    if (index < 0) return current;
    final updated = List<CartLineItem>.of(current);
    updated[index] = updated[index].copyWith(quantity: updated[index].quantity + 1);
    return updated;
  }

  List<CartLineItem> decrementLineItem(List<CartLineItem> current, String lineItemId) {
    final index = current.indexWhere((line) => line.id == lineItemId);
    if (index < 0) return current;
    final updated = List<CartLineItem>.of(current);
    final item = updated[index];
    if (item.quantity <= 1) {
      updated.removeAt(index);
    } else {
      updated[index] = item.copyWith(quantity: item.quantity - 1);
    }
    return updated;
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
