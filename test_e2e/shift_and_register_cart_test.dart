import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/features/payment_execution/presentation/widgets/cash_tender_calculator_screen.dart';
import 'package:pos/features/receipt_offline/presentation/widgets/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/widgets/calculation_details_popover.dart';
import 'package:pos/features/register/presentation/widgets/custom_amount_keypad_pane.dart';
import 'package:pos/features/register/presentation/widgets/held_orders_drawer.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Shift boot, terminal health, register cart (catalog, keypad, discount, tax, hold/resume), and cash receipt',
    (tester) async {
      await launchAndOpenShift(tester, inspectHealthModal: true);

      await tester.tap(find.byType(ProductTile).first);
      await tester.pumpAndSettle();
      await reviewPause('Added first catalog item to cart');

      await tester.tap(find.text('Keypad'));
      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byType(CustomAmountKeypadPane));
      await reviewPause('Screen 02E: Custom Amount Keypad');

      await tapVisible(
        tester,
        find.byWidgetPredicate((widget) {
          final key = widget.key;
          return key is ValueKey<String> && key.value.startsWith('custom-keypad-preset-');
        }).first,
      );
      await tapVisible(tester, find.byKey(const ValueKey<String>('custom-keypad-add-btn')));
      await reviewPause('Added custom item to cart');

      await tester.tap(find.text('Catalog'));
      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byType(ProductTile));

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-discount-member')));
      await tester.pumpAndSettle();
      await reviewPause('Applied Member 10% discount');

      await tester.tap(find.byKey(const ValueKey<String>('cart-tax-info-trigger')));
      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byType(CalculationDetailsPopover));
      await reviewPause('Opened Calculation Details popover');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey<String>('cart-hold-order-btn')));
      await tester.pumpAndSettle();
      await reviewPause('Parked current order to Held Orders');

      await tester.tap(find.byKey(const ValueKey<String>('cart-held-badge-trigger')));
      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byType(HeldOrdersDrawer));
      await reviewPause('Screen 02F: Held Orders Drawer');

      await tapVisible(tester, find.text('Resume Order').first);
      if (find.byType(HeldOrdersDrawer).evaluate().isNotEmpty) {
        final closeDrawer = find.byTooltip('Close');
        if (closeDrawer.evaluate().isNotEmpty) {
          await tester.tap(closeDrawer.last);
        } else {
          Navigator.of(tester.element(find.byType(HeldOrdersDrawer))).pop();
        }
        await tester.pumpAndSettle();
      }
      await reviewPause('Resumed held order back into cart');

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();
      await reviewPause('Opened Choose Payment Method modal');

      await pumpUntilFound(tester, find.byKey(const ValueKey<String>('tender-option-rail_cash')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-rail_cash')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(CashTenderCalculatorScreen));
      await reviewPause('Screen 03: Cash Tender Calculator');

      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-quick-chip-0')));
      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-complete-btn')));

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.byKey(const ValueKey<String>('receipt-confirmed-hero')), findsOneWidget);
      await reviewPause('Screen 04A: Cash Payment Confirmed');

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-print-btn')));
      await reviewPause('Reprinted duplicate receipt');

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));
    },
  );
}
