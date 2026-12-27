import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/enums/discount_mode.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_breakdown.dart';
import 'package:aegistill_mpos/domain/financial/order_pricing_calculator.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/bloc/cart_state.dart';
import 'package:uuid/uuid.dart';

/// Pure pricing and draft-order builder helpers extracted from `CartBloc`.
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

  /// Returns the `YYYYMMDD` date prefix for [epochMs] in local time
  /// (or with [offsetOverride] for deterministic tests).
  static String formatHeldOrderDatePrefix({required int epochMs, Duration? offsetOverride}) {
    final dt = offsetOverride != null
        ? DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).add(offsetOverride)
        : DateTime.fromMillisecondsSinceEpoch(epochMs, isUtc: true).toLocal();
    final yyyy = dt.year.toString().padLeft(4, '0');
    final mm = dt.month.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    return '$yyyy$mm$dd';
  }

  /// Formats a held order ID as `<YYYYMMDD><NNN>` with no `#` prefix.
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
    String? note,
  }) {
    final orderId = uuid.v7();
    final trimmed = note?.trim();
    return Order(
      id: orderId,
      receiptNumber: formatHeldOrderId(
        epochMs: nowMs,
        sequence: sequence,
        offsetOverride: offsetOverride,
      ),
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
}
