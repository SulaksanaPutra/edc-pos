import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/enums/tender_type.dart';

sealed class CheckoutStagingEvent extends Equatable {
  const CheckoutStagingEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class CheckoutStagingStarted extends CheckoutStagingEvent {
  const CheckoutStagingStarted({
    required this.cartSnapshot,
    required this.shiftId,
    required this.operatorId,
    required this.isEdcConnected,
    this.receiptNumber,
    this.orderNote,
  });

  final CheckoutCartSnapshot cartSnapshot;
  final String shiftId;
  final String operatorId;
  final bool isEdcConnected;
  final String? receiptNumber;
  final String? orderNote;

  @override
  List<Object?> get props => <Object?>[
    cartSnapshot,
    shiftId,
    operatorId,
    isEdcConnected,
    receiptNumber,
    orderNote,
  ];
}

final class CheckoutStagingTenderLegAdded extends CheckoutStagingEvent {
  const CheckoutStagingTenderLegAdded(this.tenderType, {this.amountMinor});

  final TenderType tenderType;
  final int? amountMinor;

  @override
  List<Object?> get props => <Object?>[tenderType, amountMinor];
}

final class CheckoutStagingTenderLegAmountChanged extends CheckoutStagingEvent {
  const CheckoutStagingTenderLegAmountChanged({required this.legId, required this.amountMinor});

  final String legId;
  final int amountMinor;

  @override
  List<Object?> get props => <Object?>[legId, amountMinor];
}

final class CheckoutStagingTenderLegRemoved extends CheckoutStagingEvent {
  const CheckoutStagingTenderLegRemoved(this.legId);

  final String legId;

  @override
  List<Object?> get props => <Object?>[legId];
}

final class CheckoutStagingSplitEvenlyRequested extends CheckoutStagingEvent {
  const CheckoutStagingSplitEvenlyRequested();
}

final class CheckoutStagingEdcConnectionStatusChanged extends CheckoutStagingEvent {
  const CheckoutStagingEdcConnectionStatusChanged({required this.isConnected});

  final bool isConnected;

  @override
  List<Object?> get props => <Object?>[isConnected];
}

final class CheckoutStagingConnectivityStatusChanged extends CheckoutStagingEvent {
  const CheckoutStagingConnectivityStatusChanged({required this.isOnline});

  final bool isOnline;

  @override
  List<Object?> get props => <Object?>[isOnline];
}

final class CheckoutStagingConfirmAndLockOrderRequested extends CheckoutStagingEvent {
  const CheckoutStagingConfirmAndLockOrderRequested();
}
