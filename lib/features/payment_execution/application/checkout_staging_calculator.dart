import 'package:aegistill_mpos/core/constants/pos_invariants.dart';
import 'package:aegistill_mpos/domain/entities/order.dart';
import 'package:aegistill_mpos/domain/entities/order_line_item.dart';
import 'package:aegistill_mpos/domain/entities/payment_leg.dart';
import 'package:aegistill_mpos/domain/enums/order_status.dart';
import 'package:aegistill_mpos/domain/enums/payment_leg_state.dart';
import 'package:aegistill_mpos/domain/enums/tender_type.dart';
import 'package:aegistill_mpos/domain/financial/idr_rounding.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';

/// Pure rail-availability, rounding, routing, and WAL lock payload builder for checkout staging.
final class CheckoutStagingCalculator {
  const CheckoutStagingCalculator();

  static const String _offlineReason = 'Requires internet connection';
  static const String _edcDisconnectedReason = 'EDC terminal disconnected';

  int computeCashRoundingDelta({
    required int preRoundingTotalMinor,
    required List<StagedTenderLeg> legs,
  }) {
    final hasCash = legs.any((leg) => leg.tenderType == TenderType.cash);
    if (!hasCash) {
      return 0;
    }
    return IdrRounding.cashRoundingDelta(preRoundingTotalMinor);
  }

  Map<TenderType, TenderRailAvailability> evaluateRailAvailability({
    required bool isOnline,
    required bool isEdcConnected,
    required List<StagedTenderLeg> legs,
    required int offlineQueuedCount,
    required int offlineCumulativeExposureMinor,
  }) {
    final edcStagedAmount = legs
        .where((leg) => leg.tenderType == TenderType.edcCard)
        .fold<int>(0, (sum, leg) => sum + leg.amountMinor);

    final result = <TenderType, TenderRailAvailability>{};
    for (final tender in TenderType.values) {
      result[tender] = switch (tender) {
        TenderType.cash => const TenderRailAvailability.available(),
        TenderType.qris || TenderType.ewallet || TenderType.loyaltyWallet =>
          isOnline
              ? const TenderRailAvailability.available()
              : const TenderRailAvailability.unavailable(_offlineReason),
        TenderType.edcCard => _evaluateEdcAvailability(
          isOnline: isOnline,
          isEdcConnected: isEdcConnected,
          edcStagedAmountMinor: edcStagedAmount,
          offlineQueuedCount: offlineQueuedCount,
          offlineCumulativeExposureMinor: offlineCumulativeExposureMinor,
        ),
      };
    }
    return Map<TenderType, TenderRailAvailability>.unmodifiable(result);
  }

  String? validateForLock({
    required CheckoutStagingState state,
    required Map<TenderType, TenderRailAvailability> rails,
  }) {
    if (state.legs.isEmpty) {
      return 'Add at least one tender leg.';
    }
    if (state.legs.any((leg) => leg.amountMinor <= 0)) {
      return 'All tender leg amounts must be greater than zero.';
    }
    if (state.remainingToAllocateMinor != 0) {
      return 'Allocated tender total must match order total.';
    }
    for (final leg in state.legs) {
      final availability = rails[leg.tenderType];
      if (availability != null && !availability.isAvailable) {
        return availability.unavailableReason;
      }
    }
    return null;
  }

  TenderRailAvailability _evaluateEdcAvailability({
    required bool isOnline,
    required bool isEdcConnected,
    required int edcStagedAmountMinor,
    required int offlineQueuedCount,
    required int offlineCumulativeExposureMinor,
  }) {
    if (!isEdcConnected) {
      return const TenderRailAvailability.unavailable(_edcDisconnectedReason);
    }
    if (isOnline) {
      return const TenderRailAvailability.available();
    }
    if (offlineQueuedCount >= PosInvariants.offlineMaxQueuedCount) {
      return const TenderRailAvailability.unavailable('Offline queue cap reached (10)');
    }
    if (edcStagedAmountMinor > PosInvariants.offlineMaxSingleTicketMinor) {
      return const TenderRailAvailability.unavailable(
        'Exceeds offline single-ticket cap (Rp 500.000)',
      );
    }
    if (offlineCumulativeExposureMinor + edcStagedAmountMinor >
        PosInvariants.offlineMaxCumulativeExposureMinor) {
      return const TenderRailAvailability.unavailable(
        'Exceeds offline cumulative exposure cap (Rp 2.000.000)',
      );
    }
    return const TenderRailAvailability.available();
  }

  String resolveTargetRoute(List<StagedTenderLeg> legs) {
    if (legs.length > 1) {
      return '/checkout/split';
    }
    return switch (legs.first.tenderType) {
      TenderType.cash => '/checkout/cash',
      TenderType.edcCard => '/checkout/edc',
      TenderType.qris => '/checkout/qris',
      TenderType.ewallet => '/checkout/ewallet',
      TenderType.loyaltyWallet => '/checkout/loyalty',
    };
  }

  Order buildLockedOrder({
    required CheckoutStagingState state,
    required String orderId,
    required int nowServerMs,
  }) {
    final cart = state.cartSnapshot;
    return Order(
      id: orderId,
      receiptNumber: state.receiptNumber,
      shiftId: state.shiftId,
      operatorId: state.operatorId,
      note: state.orderNote,
      subtotalMinor: cart.pricing.subtotalMinor,
      discountMode: cart.discountMode,
      discountMinor: cart.pricing.discountMinor,
      netTaxableMinor: cart.pricing.netTaxableMinor,
      taxMinor: cart.pricing.taxMinor,
      cashRoundingMinor: state.cashRoundingMinor,
      mdrMinor: cart.pricing.mdrMinor,
      totalMinor: state.orderTotalMinor,
      refundableRemainingMinor: state.orderTotalMinor,
      status: OrderStatus.locked,
      version: 1,
      createdAtServerMs: nowServerMs,
      updatedAtServerMs: nowServerMs,
    );
  }

  List<OrderLineItem> buildOrderLineItems({
    required CheckoutStagingState state,
    required String orderId,
    required String Function() nextId,
  }) {
    return <OrderLineItem>[
      for (final item in state.cartSnapshot.items)
        OrderLineItem(
          id: nextId(),
          orderId: orderId,
          catalogItemId: item.catalogItemId,
          sku: item.sku,
          name: item.name,
          unitPriceMinor: item.unitPriceMinor,
          quantity: item.quantity,
          lineTotalMinor: item.lineTotalMinor,
          customNote: item.customNote,
        ),
    ];
  }

  List<PaymentLeg> buildPaymentLegs({
    required CheckoutStagingState state,
    required String orderId,
    required int nowServerMs,
    required String Function() nextId,
  }) {
    return <PaymentLeg>[
      for (var i = 0; i < state.legs.length; i++)
        PaymentLeg(
          id: nextId(),
          orderId: orderId,
          legIndex: i,
          idempotencyKey: nextId(),
          tenderType: state.legs[i].tenderType,
          amountMinor: state.legs[i].amountMinor,
          fsmState: PaymentLegState.initiated,
          fsmRank: PaymentLegState.initiated.rank,
          serverEventSeq: 0,
          createdAtServerMs: nowServerMs,
          updatedAtServerMs: nowServerMs,
        ),
    ];
  }
}
