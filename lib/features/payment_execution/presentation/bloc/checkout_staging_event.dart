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

final class TenderLegAdded extends CheckoutStagingEvent {
  const TenderLegAdded(this.tenderType, {this.amountMinor});

  final TenderType tenderType;
  final int? amountMinor;

  @override
  List<Object?> get props => <Object?>[tenderType, amountMinor];
}

final class TenderLegAmountChanged extends CheckoutStagingEvent {
  const TenderLegAmountChanged({required this.legId, required this.amountMinor});

  final String legId;
  final int amountMinor;

  @override
  List<Object?> get props => <Object?>[legId, amountMinor];
}

final class TenderLegRemoved extends CheckoutStagingEvent {
  const TenderLegRemoved(this.legId);

  final String legId;

  @override
  List<Object?> get props => <Object?>[legId];
}

final class SplitEvenlyRequested extends CheckoutStagingEvent {
  const SplitEvenlyRequested();
}

final class EdcConnectionStatusChanged extends CheckoutStagingEvent {
  const EdcConnectionStatusChanged({required this.isConnected});

  final bool isConnected;

  @override
  List<Object?> get props => <Object?>[isConnected];
}

final class ConnectivityStatusChanged extends CheckoutStagingEvent {
  const ConnectivityStatusChanged({required this.isOnline});

  final bool isOnline;

  @override
  List<Object?> get props => <Object?>[isOnline];
}

final class ConfirmAndLockOrderRequested extends CheckoutStagingEvent {
  const ConfirmAndLockOrderRequested();
}
