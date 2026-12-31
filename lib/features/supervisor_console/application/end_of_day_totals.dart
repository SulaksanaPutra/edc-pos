import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

final class EndOfDayTotals extends Equatable {
  const EndOfDayTotals({
    required this.openingFloat,
    required this.paidLegs,
    required this.heldOrderCount,
    required this.unfinishedPaymentCount,
    this.terminalCard,
    this.bankCard,
    this.bankDigital,
  });

  final Money openingFloat;
  final List<PaymentLeg> paidLegs;
  final int heldOrderCount;
  final int unfinishedPaymentCount;
  final Money? terminalCard;
  final Money? bankCard;
  final Money? bankDigital;

  Money get cardSales => _sum(<TenderType>{TenderType.edcCard});

  Money get digitalSales => _sum(<TenderType>{TenderType.qris, TenderType.virtualAccount});

  Money get cashSales => _sum(<TenderType>{TenderType.cash});

  Money get expectedCash => openingFloat + cashSales;

  bool get hasAllSources => terminalCard != null && bankCard != null && bankDigital != null;

  Money _sum(Set<TenderType> tenders) => paidLegs
      .where((leg) => tenders.contains(leg.tenderType))
      .fold<Money>(Money.zero(openingFloat.currency), (sum, leg) => sum + leg.amountMinor);

  @override
  List<Object?> get props => <Object?>[
    openingFloat,
    paidLegs,
    heldOrderCount,
    unfinishedPaymentCount,
    terminalCard,
    bankCard,
    bankDigital,
  ];
}
