import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/copy/strings/receipt_strings_en.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';

import 'support/store_money_fixtures.dart';

List<String> _printCash({required int exactMinor, required int roundingMinor, int? tendered}) {
  final total = Money(exactMinor + roundingMinor, usd);
  return ReceiptPrintFormatter.formatItemizedReceiptLines(
    strings: const ReceiptStringsEn(),
    orderId: '20261231001',
    totalMinor: total,
    railLabel: 'Cash',
    printCountBeforeIncrement: 0,
    cashTenderedMinor: tendered == null ? null : Money(tendered, usd),
    order: Order(
      id: '20261231001',
      receiptNumber: '#20261231001',
      shiftId: 'shift-1',
      operatorId: 'op-1',
      subtotalMinor: Money(exactMinor, usd),
      discountMode: DiscountMode.none,
      discountMinor: const Money(0, usd),
      netTaxableMinor: Money(exactMinor, usd),
      tax: usdStoreMoney.tax,
      taxMinor: const Money(0, usd),
      cashRoundingMinor: Money(roundingMinor, usd),
      mdrMinor: const Money(0, usd),
      totalMinor: total,
      refundableRemainingMinor: total,
      status: OrderStatus.paid,
      version: 1,
      createdAtServerMs: 0,
      updatedAtServerMs: 0,
    ),
  );
}

void main() {
  test('a rounded-up cash receipt adds up and shows the change', () {
    expect(
      _printCash(exactMinor: 514, roundingMinor: 1, tendered: 1000),
      containsAllInOrder(<String>[
        r'Subtotal | $5.14',
        r'Rounding | +$0.01',
        r'TOTAL | $5.15',
        r'Cash received | $10.00',
        r'Change | $4.85',
      ]),
    );
  });

  test('a rounded-down cash receipt shows the amount taken off', () {
    expect(
      _printCash(exactMinor: 1407, roundingMinor: -2, tendered: 1405),
      containsAllInOrder(<String>[
        r'Rounding | -$0.02',
        r'TOTAL | $14.05',
        r'Cash received | $14.05',
        r'Change | $0.00',
      ]),
    );
  });

  test('a receipt without rounding or cash has no extra lines', () {
    final text = _printCash(exactMinor: 1405, roundingMinor: 0).join('\n');
    expect(text, isNot(contains('Rounding')));
    expect(text, isNot(contains('Cash received')));
    expect(text, isNot(contains('Change')));
  });
}
