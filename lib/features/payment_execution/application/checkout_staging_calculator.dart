import 'dart:math';

import 'package:pos/core/constants/pos_invariants.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/store_money_settings.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/money_rounding.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';

final class CheckoutStagingCalculator {
  const CheckoutStagingCalculator(this.settings);

  final StoreMoneySettings settings;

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
    return MoneyRounding.cashRoundingDelta(
      Money(preRoundingTotalMinor, settings.currency),
      settings.cashRoundingStep,
    ).minor;
  }

  int? resolveLegAmount({
    required CheckoutStagingState state,
    required TenderType tenderType,
    int? requestedMinor,
  }) {
    final roundingDelta = computeCashRoundingDelta(
      preRoundingTotalMinor: state.preRoundingTotalMinor,
      legs: <StagedTenderLeg>[
        ...state.legs,
        StagedTenderLeg(id: '', tenderType: tenderType, amountMinor: 0),
      ],
    );
    final payable = state.preRoundingTotalMinor + roundingDelta - state.allocatedTotalMinor;
    final remaining = state.remainingToAllocateMinor;
    if (requestedMinor == null) {
      return max(0, payable);
    }
    if (payable <= 0 || requestedMinor <= 0) {
      return null;
    }
    if (requestedMinor == remaining) {
      return payable;
    }
    if (requestedMinor > max(payable, remaining)) {
      return null;
    }
    return min(requestedMinor, payable);
  }

  List<StagedTenderLeg> trimToTotal({required List<StagedTenderLeg> legs, required int total}) {
    var excess = legs.fold<int>(0, (sum, leg) => sum + leg.amountMinor) - total;
    if (excess <= 0) {
      return legs;
    }
    final trimmed = <StagedTenderLeg>[];
    for (final leg in legs.reversed) {
      final reduction = min(excess, leg.amountMinor);
      excess -= reduction;
      if (leg.amountMinor > reduction) {
        trimmed.add(leg.copyWith(amountMinor: leg.amountMinor - reduction));
      }
    }
    return trimmed.reversed.toList(growable: false);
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
        TenderType.qris || TenderType.virtualAccount =>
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
    if (edcStagedAmountMinor > settings.offlineMaxSingleTicket.minor) {
      return TenderRailAvailability.unavailable(
        'Exceeds offline single-ticket cap (${settings.offlineMaxSingleTicket.format()})',
      );
    }
    if (offlineCumulativeExposureMinor + edcStagedAmountMinor >
        settings.offlineMaxCumulativeExposure.minor) {
      return TenderRailAvailability.unavailable(
        'Exceeds offline cumulative exposure cap (${settings.offlineMaxCumulativeExposure.format()})',
      );
    }
    return const TenderRailAvailability.available();
  }

  List<StagedTenderLeg> splitEvenly({required List<StagedTenderLeg> legs, required int total}) {
    final shares = MoneyRounding.allocateEqually(Money(total, settings.currency), legs.length);
    return <StagedTenderLeg>[
      for (var i = 0; i < legs.length; i++) legs[i].copyWith(amountMinor: shares[i].minor),
    ];
  }

  String resolveTargetRoute(List<StagedTenderLeg> legs) {
    if (legs.length > 1) {
      return Routes.checkoutSplit;
    }
    return switch (legs.first.tenderType) {
      TenderType.cash => Routes.checkoutCash,
      TenderType.edcCard => Routes.checkoutEdc,
      TenderType.qris => Routes.checkoutQris,
      TenderType.virtualAccount => Routes.checkoutVirtualAccount,
    };
  }

  Order buildLockedOrder({
    required CheckoutStagingState state,
    required String orderId,
    required String receiptNumber,
    required int nowServerMs,
  }) {
    final cart = state.cartSnapshot;
    return Order(
      id: orderId,
      receiptNumber: receiptNumber,
      shiftId: state.shiftId,
      operatorId: state.operatorId,
      note: state.orderNote,
      subtotalMinor: cart.pricing.subtotalMinor,
      discountMode: cart.discountMode,
      discountMinor: cart.pricing.discountMinor,
      netTaxableMinor: cart.pricing.netTaxableMinor,
      tax: cart.pricing.tax,
      taxMinor: cart.pricing.taxMinor,
      cashRoundingMinor: Money(state.cashRoundingMinor, settings.currency),
      mdrMinor: cart.pricing.mdrMinor,
      depositPaidMinor: cart.pricing.depositPaidMinor,
      totalMinor: Money(state.orderTotalMinor, settings.currency),
      refundableRemainingMinor:
          Money(state.orderTotalMinor, settings.currency) + cart.pricing.depositPaidMinor,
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
          amountMinor: Money(state.legs[i].amountMinor, settings.currency),
          fsmState: PaymentLegState.initiated,
          fsmRank: PaymentLegState.initiated.rank,
          serverEventSeq: 0,
          createdAtServerMs: nowServerMs,
          updatedAtServerMs: nowServerMs,
        ),
    ];
  }
}
