import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/supervisor_console/application/end_of_day_totals.dart';

import 'store_money_fixtures.dart';

PaymentLeg paidLeg(TenderType tender, int amountMinor, {required String orderId}) => PaymentLeg(
  id: 'leg-$orderId',
  orderId: orderId,
  legIndex: 1,
  idempotencyKey: 'key-$orderId',
  tenderType: tender,
  amountMinor: Money(amountMinor, idr),
  fsmState: PaymentLegState.paid,
  fsmRank: PaymentLegState.paid.rank,
  serverEventSeq: 1,
  createdAtServerMs: 1735000000000,
  updatedAtServerMs: 1735000000000,
);

EndOfDayTotals endOfDayTotals({
  int openingFloatMinor = 0,
  int cardMinor = 0,
  int digitalMinor = 0,
  int cashMinor = 0,
  int? terminalCardMinor,
  int? bankCardMinor,
  int? bankDigitalMinor,
  int heldOrderCount = 0,
  int unfinishedPaymentCount = 0,
}) {
  Money? optional(int? minor) => minor == null ? null : Money(minor, idr);
  return EndOfDayTotals(
    openingFloat: Money(openingFloatMinor, idr),
    paidLegs: <PaymentLeg>[
      if (cardMinor > 0) paidLeg(TenderType.edcCard, cardMinor, orderId: 'ord-card'),
      if (digitalMinor > 0) paidLeg(TenderType.qris, digitalMinor, orderId: 'ord-qris'),
      if (cashMinor > 0) paidLeg(TenderType.cash, cashMinor, orderId: 'ord-cash'),
    ],
    heldOrderCount: heldOrderCount,
    unfinishedPaymentCount: unfinishedPaymentCount,
    terminalCard: optional(terminalCardMinor),
    bankCard: optional(bankCardMinor),
    bankDigital: optional(bankDigitalMinor),
  );
}
