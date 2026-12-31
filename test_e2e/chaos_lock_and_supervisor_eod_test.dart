import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_lock_modal.dart';
import 'package:pos/features/chaos_console/presentation/screens/staging_chaos_cockpit_screen.dart';
import 'package:pos/features/payment_execution/presentation/screens/cash_tender_calculator_screen.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/cash_drawer_count_card.dart';

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Chaos printer fault recovery, terminal lock/unlock, supervisor history, and EOD settlement',
    (tester) async {
      requireStore('default');
      await turnScreen(tester, kTabletLandscape);
      await launchAndOpenShift(tester);
      await resetSimulator(cardBalanceMinor: 0);

      await openCashierSessionMenu(tester);
      await reviewPause('Opened Cashier Session menu');

      final chaosAction = find.byKey(const ValueKey<String>('session-action-chaos'));
      await pumpUntilFound(tester, chaosAction);
      await tester.tap(chaosAction);
      await settle(tester);

      await pumpUntilFound(tester, find.byType(StagingChaosCockpitScreen));
      await reviewPause('Screen 06A: Staging Chaos Fault Console');

      final printerJamToggle = find.byKey(
        const ValueKey<String>('chaos-toggle-Jam Printer Post-Approval'),
      );
      await tester.ensureVisible(printerJamToggle);
      await tester.tap(printerJamToggle);
      await settle(tester);
      expect(find.textContaining('1/15 Active'), findsOneWidget);
      await reviewPause('Armed fault: Jam Printer Post-Approval');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await settle(tester);

      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await pumpUntilFound(tester, find.byType(ProductTile));
      await tester.tap(find.byType(ProductTile).first);
      await settle(tester);

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-rail_cash')));
      await settle(tester);
      await pumpUntilFound(tester, find.byType(CashTenderCalculatorScreen));
      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-quick-chip-0')));
      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-complete-btn')));

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      await setPrinterHasPaper(hasPaper: false);
      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-print-btn')));
      expect(find.textContaining('Printer fault:'), findsOneWidget);
      await reviewPause('Payment stays confirmed while the printer has a fault');
      await setPrinterHasPaper(hasPaper: true);

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      await openCashierSessionMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('session-action-chaos')));
      await settle(tester);
      await pumpUntilFound(tester, find.byType(StagingChaosCockpitScreen));
      await tester.tap(find.byKey(const ValueKey<String>('chaos-clear-all-btn')));
      await settle(tester);
      expect(find.textContaining('0/15 Active'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await settle(tester);

      await openCashierSessionMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('session-action-lock')));
      await settle(tester);

      await pumpUntilFound(tester, find.byType(TerminalLockModal));
      await reviewPause('Terminal Locked modal active');

      await tapKey(tester, 'lock-mode-owner');
      await enterPin(tester, '123456');
      await tapVisible(tester, find.byKey(const ValueKey<String>('terminal-unlock-submit')));
      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await reviewPause('Terminal unlocked cleanly');

      await closeCartSheetIfMobile(tester);
      await openCashierSessionMenu(tester);

      final supervisorAction = find.byKey(const ValueKey<String>('session-action-supervisor'));
      await pumpUntilFound(tester, supervisorAction);
      await tester.tap(supervisorAction);
      await settle(tester);

      final authorizeBtn = find.byKey(const ValueKey<String>('supervisor-authorize-btn'));
      if (authorizeBtn.evaluate().isNotEmpty) {
        await reviewPause('Supervisor Elevation modal: entering supervisor PIN');
        await enterPin(tester, '123456');
        await tapVisible(tester, authorizeBtn);
      }

      await pumpUntilFound(tester, find.byType(SupervisorConsoleScreen));
      await reviewPause('Screen 05: Supervisor Console — Exceptions tab');

      await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-historyReversals')));
      await settle(tester);
      expect(
        find.byWidgetPredicate((widget) {
          final key = widget.key;
          return key is ValueKey<String> && key.value.startsWith('history-row-');
        }),
        findsWidgets,
      );
      await reviewPause('Viewed Transaction History');

      await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-endOfDay')));
      await settle(tester);
      final drawer = find.byType(CashDrawerCountCard);
      await pumpUntilFound(tester, drawer);
      await reviewPause('Viewed End of Day Reconciliation tab');

      final expectedCash = tester.widget<CashDrawerCountCard>(drawer).expectedCash;
      await tapKey(tester, 'eod-count-cash-btn');
      for (final digit in '${expectedCash.minor}'.split('')) {
        await tapVisible(tester, find.byKey(ValueKey<String>('keypad-digit-$digit')));
      }
      await tapKey(tester, 'eod-counted-cash-apply');
      await pumpUntilFound(tester, find.text('Totals Match'));
      await reviewPause('Counted cash matches the expected cash');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('eod-settle-batch-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('eod-settle-batch-btn')));
      await settle(tester);

      await pumpUntilFound(tester, find.byType(OpenShiftScreen));
      await reviewPause('EOD settled; returned cleanly to Open Shift');
    },
  );
}
