import 'package:flutter_test/flutter_test.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/value_objects/money.dart';

import 'support/store_money_fixtures.dart';

Map<String, Object?> _payload([Map<String, Object?> overrides = const <String, Object?>{}]) =>
    <String, Object?>{
      'bookingCode': 'BK-1',
      'guestName': 'Raka',
      'totalAmountMinor': 3000,
      'paidAmountMinor': 1000,
      'status': 'deposit_paid',
      'items': <Object?>[
        <String, Object?>{'name': 'Package', 'unitPriceMinor': 3000, 'quantity': 1},
      ],
      ...overrides,
    };

void main() {
  test('parses a valid booking and derives the remaining balance', () {
    final booking = Booking.fromJson(_payload(), idr);

    expect(booking.remainingBalanceMinor, const Money(2000, idr));
    expect(booking.items.single.name, 'Package');
  });

  test('accepts a booking without items', () {
    expect(Booking.fromJson(_payload(<String, Object?>{'items': null}), idr).items, isEmpty);
  });

  final invalid = <String, Map<String, Object?>>{
    'negative total': <String, Object?>{'totalAmountMinor': -1},
    'negative deposit': <String, Object?>{'paidAmountMinor': -1},
    'negative balance': <String, Object?>{'remainingBalanceMinor': -1},
    'non-integer deposit': <String, Object?>{'paidAmountMinor': '1000'},
    'items that are not a list': <String, Object?>{'items': 'broken'},
    'a malformed item': <String, Object?>{
      'items': <Object?>['broken'],
    },
    'a negative item price': <String, Object?>{
      'items': <Object?>[
        <String, Object?>{'name': 'Package', 'unitPriceMinor': -1},
      ],
    },
    'a zero item quantity': <String, Object?>{
      'items': <Object?>[
        <String, Object?>{'name': 'Package', 'unitPriceMinor': 1, 'quantity': 0},
      ],
    },
  };
  for (final MapEntry(key: name, value: overrides) in invalid.entries) {
    test('rejects $name', () {
      expect(() => Booking.fromJson(_payload(overrides), idr), throwsFormatException);
    });
  }
}
