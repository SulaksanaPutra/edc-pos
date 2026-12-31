import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/register/presentation/widgets/replace_booking_modal.dart';

import '../unit/support/store_money_fixtures.dart';

Booking _booking(String code, String guest) => Booking(
  bookingCode: code,
  guestName: guest,
  totalAmountMinor: const Money(350000, idr),
  paidAmountMinor: zeroIdr,
  remainingBalanceMinor: const Money(350000, idr),
  status: BookingStatus.pendingPayment,
);

void main() {
  final maya = _booking('APT-104', 'Maya Kartika');
  final dewi = _booking('APT-108', 'Dewi Lestari');

  Future<List<bool>> ask(WidgetTester tester, {required Booking? current}) async {
    final answers = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async => answers.add(
                await ReplaceBookingModal.confirmIfNeeded(
                  context: context,
                  current: current,
                  next: dewi,
                ),
              ),
              child: const Text('Choose'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Choose'));
    await tester.pumpAndSettle();
    return answers;
  }

  testWidgets('no question when the ticket has no other booking', (tester) async {
    expect(await ask(tester, current: null), <bool>[true]);
    expect(await ask(tester, current: dewi), <bool>[true]);
    expect(find.byType(ReplaceBookingModal), findsNothing);
  });

  for (final (key, answer) in const <(String, bool)>[
    ('booking-replace-keep-btn', false),
    ('booking-replace-confirm-btn', true),
  ]) {
    testWidgets('$key answers $answer', (tester) async {
      final answers = await ask(tester, current: maya);
      expect(find.textContaining('Maya Kartika'), findsWidgets);
      expect(find.textContaining('Dewi Lestari'), findsOneWidget);
      await tester.tap(find.byKey(ValueKey<String>(key)));
      await tester.pumpAndSettle();
      expect(answers, <bool>[answer]);
      expect(find.byType(ReplaceBookingModal), findsNothing);
    });
  }
}
