import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/tender_type.dart';

final class StagedTenderLeg extends Equatable {
  const StagedTenderLeg({required this.id, required this.tenderType, required this.amountMinor});

  final String id;
  final TenderType tenderType;
  final int amountMinor;

  StagedTenderLeg copyWith({TenderType? tenderType, int? amountMinor}) {
    return StagedTenderLeg(
      id: id,
      tenderType: tenderType ?? this.tenderType,
      amountMinor: amountMinor ?? this.amountMinor,
    );
  }

  @override
  List<Object?> get props => <Object?>[id, tenderType, amountMinor];
}

final class TenderRailAvailability extends Equatable {
  const TenderRailAvailability({required this.isAvailable, this.unavailableReason});

  const TenderRailAvailability.available() : isAvailable = true, unavailableReason = null;

  const TenderRailAvailability.unavailable(String reason)
    : isAvailable = false,
      unavailableReason = reason;

  final bool isAvailable;
  final String? unavailableReason;

  @override
  List<Object?> get props => <Object?>[isAvailable, unavailableReason];
}

final class CheckoutStagingState extends Equatable {
  const CheckoutStagingState({
    required this.cartSnapshot,
    this.shiftId = '',
    this.operatorId = '',
    this.receiptNumber = '',
    this.orderNote,
    this.preRoundingTotalMinor = 0,
    this.cashRoundingMinor = 0,
    this.orderTotalMinor = 0,
    this.legs = const <StagedTenderLeg>[],
    this.isOnline = true,
    this.isEdcConnected = true,
    this.offlineQueuedCount = 0,
    this.offlineCumulativeExposureMinor = 0,
    this.railAvailability = const <TenderType, TenderRailAvailability>{},
    this.isLocking = false,
    this.lockedOrderId,
    this.lockedLegs = const <PaymentLeg>[],
    this.targetRoute,
    this.errorMessage,
    this.hasSaveFailed = false,
  });

  final CheckoutCartSnapshot cartSnapshot;
  final String shiftId;
  final String operatorId;
  final String receiptNumber;
  final String? orderNote;
  final int preRoundingTotalMinor;
  final int cashRoundingMinor;
  final int orderTotalMinor;
  final List<StagedTenderLeg> legs;
  final bool isOnline;
  final bool isEdcConnected;
  final int offlineQueuedCount;
  final int offlineCumulativeExposureMinor;
  final Map<TenderType, TenderRailAvailability> railAvailability;
  final bool isLocking;
  final String? lockedOrderId;
  final List<PaymentLeg> lockedLegs;
  final String? targetRoute;
  final String? errorMessage;
  final bool hasSaveFailed;

  int get allocatedTotalMinor => legs.fold<int>(0, (sum, leg) => sum + leg.amountMinor);

  int get remainingToAllocateMinor => orderTotalMinor - allocatedTotalMinor;

  bool get hasCashLeg => legs.any((leg) => leg.tenderType == TenderType.cash);

  bool get canLock =>
      !isLocking &&
      lockedOrderId == null &&
      legs.isNotEmpty &&
      remainingToAllocateMinor == 0 &&
      legs.every((leg) {
        final availability = railAvailability[leg.tenderType];
        return leg.amountMinor > 0 && (availability == null || availability.isAvailable);
      });

  CheckoutStagingState copyWith({
    CheckoutCartSnapshot? cartSnapshot,
    String? shiftId,
    String? operatorId,
    String? receiptNumber,
    String? orderNote,
    bool clearOrderNote = false,
    int? preRoundingTotalMinor,
    int? cashRoundingMinor,
    int? orderTotalMinor,
    List<StagedTenderLeg>? legs,
    bool? isOnline,
    bool? isEdcConnected,
    int? offlineQueuedCount,
    int? offlineCumulativeExposureMinor,
    Map<TenderType, TenderRailAvailability>? railAvailability,
    bool? isLocking,
    String? lockedOrderId,
    bool clearLockedOrderId = false,
    List<PaymentLeg>? lockedLegs,
    String? targetRoute,
    bool clearTargetRoute = false,
    String? errorMessage,
    bool? hasSaveFailed,
    bool clearErrorMessage = false,
  }) {
    return CheckoutStagingState(
      cartSnapshot: cartSnapshot ?? this.cartSnapshot,
      shiftId: shiftId ?? this.shiftId,
      operatorId: operatorId ?? this.operatorId,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      orderNote: clearOrderNote ? null : (orderNote ?? this.orderNote),
      preRoundingTotalMinor: preRoundingTotalMinor ?? this.preRoundingTotalMinor,
      cashRoundingMinor: cashRoundingMinor ?? this.cashRoundingMinor,
      orderTotalMinor: orderTotalMinor ?? this.orderTotalMinor,
      legs: legs ?? this.legs,
      isOnline: isOnline ?? this.isOnline,
      isEdcConnected: isEdcConnected ?? this.isEdcConnected,
      offlineQueuedCount: offlineQueuedCount ?? this.offlineQueuedCount,
      offlineCumulativeExposureMinor:
          offlineCumulativeExposureMinor ?? this.offlineCumulativeExposureMinor,
      railAvailability: railAvailability ?? this.railAvailability,
      isLocking: isLocking ?? this.isLocking,
      lockedOrderId: clearLockedOrderId ? null : (lockedOrderId ?? this.lockedOrderId),
      lockedLegs: lockedLegs ?? this.lockedLegs,
      targetRoute: clearTargetRoute ? null : (targetRoute ?? this.targetRoute),
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
      hasSaveFailed: hasSaveFailed ?? (!clearErrorMessage && this.hasSaveFailed),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    cartSnapshot,
    shiftId,
    operatorId,
    receiptNumber,
    orderNote,
    preRoundingTotalMinor,
    cashRoundingMinor,
    orderTotalMinor,
    legs,
    isOnline,
    isEdcConnected,
    offlineQueuedCount,
    offlineCumulativeExposureMinor,
    railAvailability,
    isLocking,
    lockedOrderId,
    lockedLegs,
    targetRoute,
    errorMessage,
    hasSaveFailed,
  ];
}
