import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';

import 'e2e_helpers.dart';

const Map<String, int> _mayasTicket = <String, int>{
  'Balayage Color (Nadia)': 1,
  'Signature Haircut': 1,
};

const Map<String, int> _dewisTicket = <String, int>{
  'Japanese Head Spa (Rina)': 1,
  'Signature Haircut': 1,
};

Future<void> _chooseAppointment(WidgetTester tester, String code) async {
  await tapKey(tester, 'cap-header-lumina_booking_lookup');
  await tapKey(tester, 'salon-appt-$code');
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A second appointment never replaces the first one silently', (tester) async {
    requireStore('lumina');
    await turnScreen(tester, kTabletLandscape);
    await launchAndOpenShift(tester);
    await resetSimulator(cardBalanceMinor: 2000000);
    await clearRequestLog();
    await addProduct(tester, 'Signature Haircut');

    await _chooseAppointment(tester, 'APT-104');
    await reviewPause('Appointment of Maya Kartika on the ticket');
    expect(readCartLines(tester), _mayasTicket);
    expect(readCartTotalMinor(tester), 921300);

    await _chooseAppointment(tester, 'APT-108');
    await reviewPause('Chose the appointment of Dewi Lestari');
    expect(
      readCartLines(tester),
      _mayasTicket,
      reason: 'The first appointment was removed silently',
    );
    await tapKey(tester, 'booking-replace-keep-btn');
    expect(readCartLines(tester), _mayasTicket);
    expect(readCartTotalMinor(tester), 921300);

    await _chooseAppointment(tester, 'APT-108');
    await tapKey(tester, 'booking-replace-confirm-btn');
    await reviewPause('Cashier replaced the appointment');
    expect(readCartLines(tester), _dewisTicket);
    expect(readCartTotalMinor(tester), 588300);

    await choosePaymentMethod(tester, 'rail_edc_card');
    await tapCardOnTerminal(tester, amountMinor: 588300);
    await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
    await tester.pump(const Duration(seconds: 1));
    final checkIns = (await readRequestLog()).where((entry) => entry.endsWith('/check-in'));
    expect(checkIns, <String>['POST /v1/tenants/lumina/bookings/APT-108/check-in']);
  });
}
