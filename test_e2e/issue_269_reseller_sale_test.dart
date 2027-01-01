import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/core/ui/primitives/pos_select_field.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_sale_tile.dart';
import 'package:pos/main_staging.dart' as app;

import 'e2e_helpers.dart';

const String _customer = 'Reseller Test Customer';

Finder _key(String value) => find.byKey(ValueKey<String>(value));

Future<void> _openResellerMenu(WidgetTester tester) async {
  await openCashierSessionMenu(tester);
  await pumpUntilFound(tester, _key('session-action-reseller-sales'));
}

Future<void> _signInAsReseller(WidgetTester tester) async {
  await tapKey(tester, 'reseller-sign-in-cta');
  await _typeInto(tester, 'reseller-code-input', 'RS-001');
  await enterPin(tester, kDemoPin);
  await tapKey(tester, 'reseller-sign-in-submit');
  await pumpUntilFound(tester, find.byType(RegisterScreen));
}

Future<void> _fillBooking(WidgetTester tester) async {
  await _typeInto(tester, 'reseller-booking-name', _customer);
  final day = tester.widget<PosSelectField<DateTime>>(_key('reseller-booking-day'));
  day.onChanged!(day.options[1].value);
  tester.widget<PosSelectField<int>>(_key('reseller-booking-time')).onChanged!(9 * 60);
  await settle(tester);
  await tapKey(tester, 'reseller-booking-continue');
}

Future<void> _typeInto(WidgetTester tester, String key, String text) async {
  await pumpUntilFound(tester, _key(key));
  await tester.enterText(find.descendant(of: _key(key), matching: find.byType(EditableText)), text);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(seconds: 1));
  await settle(tester);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('A reseller sells a booking, the store checks it in, and commission shows', (
    tester,
  ) async {
    requireStore('default');
    await turnScreen(tester, kTabletLandscape);
    await resetSimulator(cardBalanceMinor: 2000000);
    await app.main();
    await GetIt.instance<LanguageSession>().selectForTerminal(AppLanguage.english);
    await signInAsStaff(tester);
    await pumpUntilFound(tester, find.byType(OpenShiftScreen));

    await _signInAsReseller(tester);
    await reviewPause('Reseller signed in without a shift');
    await addProduct(tester, kSplitProducts.first);
    await tapKey(tester, 'cart-charge-btn');
    await _fillBooking(tester);
    await tapKey(tester, 'tender-option-rail_qris');
    await pumpUntilFound(tester, _key('qris-canvas-box'));
    await payQris(tester);
    await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
    await pumpUntilFound(tester, _key('reseller-booking-code'));
    final bookingCode = tester.widget<SelectableText>(_key('reseller-booking-code')).data!;
    await reviewPause('Customer paid, booking $bookingCode created');
    await tapKey(tester, 'receipt-start-new-sale-btn');

    await _openResellerMenu(tester);
    await tapKey(tester, 'session-action-reseller-sales');
    await pumpUntilFound(tester, find.byType(ResellerSaleTile));
    final sale = tester
        .widgetList<ResellerSaleTile>(find.byType(ResellerSaleTile))
        .map((tile) => tile.sale)
        .singleWhere((entry) => entry.bookingCode == bookingCode);
    expect(sale.guestName, _customer);
    expect(sale.commissionMinor.isPositive, isTrue);
    await reviewPause('Reseller sees the commission');
    await tapKey(tester, 'reseller-sales-back-btn');

    await _openResellerMenu(tester);
    await tapKey(tester, 'session-action-reseller-sign-out');
    await pumpUntilFound(tester, find.byType(OpenShiftScreen));
    await logInAndOpenShift(tester);

    await tapKey(tester, 'pos-booking-lookup-btn');
    await _typeInto(tester, 'booking-code-input', bookingCode);
    await tapKey(tester, 'booking-find-btn');
    await pumpUntilFound(tester, _key('booking-confirm-checkin-btn'));
    expect(find.text(_customer), findsWidgets);
    expect(
      _key('booking-proceed-payment-btn'),
      findsNothing,
      reason: 'The customer already paid everything',
    );
    await tapKey(tester, 'booking-confirm-checkin-btn');
    await pumpUntilFound(tester, _key('booking-checked-in-banner'));
  });
}
