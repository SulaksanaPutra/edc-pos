import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/checkout_cart_snapshot.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_breakdown.dart';
import 'package:pos/features/payment_execution/application/checkout_staging_calculator.dart';
import 'package:pos/features/payment_execution/presentation/bloc/checkout_staging_state.dart';

import 'support/store_money_fixtures.dart';

CheckoutStagingState _bill(
  int totalMinor, {
  List<StagedTenderLeg> legs = const <StagedTenderLeg>[],
  int cashRoundingMinor = 0,
}) => CheckoutStagingState(
  cartSnapshot: CheckoutCartSnapshot(pricing: OrderPricingBreakdown.empty(usdStoreMoney)),
  preRoundingTotalMinor: totalMinor,
  orderTotalMinor: totalMinor + cashRoundingMinor,
  cashRoundingMinor: cashRoundingMinor,
  legs: legs,
);

StagedTenderLeg _paid(String id, TenderType type, int amountMinor) =>
    StagedTenderLeg(id: id, tenderType: type, amountMinor: amountMinor);

void main() {
  const calculator = CheckoutStagingCalculator(usdStoreMoney);

  for (final (state, tender, requested, expected)
      in <(CheckoutStagingState, TenderType, int?, int?)>[
        (_bill(1407), TenderType.edcCard, 500, 500),
        (_bill(1407), TenderType.edcCard, 1407, 1407),
        (_bill(1407), TenderType.edcCard, 1408, null),
        (_bill(1407), TenderType.edcCard, 0, null),
        (_bill(1407), TenderType.edcCard, null, 1407),
        (_bill(1407), TenderType.cash, 1407, 1405),
        (_bill(1407), TenderType.cash, null, 1405),
        (_bill(1407), TenderType.cash, 2000, null),
        (_bill(1408), TenderType.cash, 1408, 1410),
        (
          _bill(1407, legs: <StagedTenderLeg>[_paid('a', TenderType.edcCard, 500)]),
          TenderType.cash,
          907,
          905,
        ),
        (
          _bill(1407, legs: <StagedTenderLeg>[_paid('a', TenderType.edcCard, 1407)]),
          TenderType.qris,
          100,
          null,
        ),
      ]) {
    test(
      '${tender.name} of $requested on ${state.remainingToAllocateMinor} left gives $expected',
      () {
        expect(
          calculator.resolveLegAmount(state: state, tenderType: tender, requestedMinor: requested),
          expected,
        );
      },
    );
  }

  test('a payment without an amount becomes an empty part when nothing is left', () {
    expect(
      calculator.resolveLegAmount(
        state: _bill(1407, legs: <StagedTenderLeg>[_paid('a', TenderType.edcCard, 1407)]),
        tenderType: TenderType.qris,
      ),
      0,
    );
  });

  test('removing a cash payment never leaves more paid than the bill', () {
    final kept = calculator.trimToTotal(
      legs: <StagedTenderLeg>[
        _paid('a', TenderType.edcCard, 1000),
        _paid('b', TenderType.qris, 409),
      ],
      total: 1408,
    );
    expect(kept.map((leg) => leg.amountMinor), <int>[1000, 408]);
  });
}
