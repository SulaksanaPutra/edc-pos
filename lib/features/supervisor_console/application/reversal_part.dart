import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

final class ReversalPart extends Equatable {
  const ReversalPart({required this.amount, this.leg});

  final PaymentLeg? leg;
  final Money amount;

  bool get isCredit => leg == null;

  bool get isCard => leg?.tenderType == TenderType.edcCard;

  bool get isCash => leg?.tenderType == TenderType.cash;

  bool get isBank =>
      leg?.tenderType == TenderType.qris || leg?.tenderType == TenderType.virtualAccount;

  @override
  List<Object?> get props => <Object?>[leg, amount];
}
