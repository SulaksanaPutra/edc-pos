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

import 'e2e_helpers.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Chaos printer fault recovery, terminal lock/unlock, supervisor history, and EOD settlement',
    (tester) async {
      await launchAndOpenShift(tester);

      await openCashierSessionMenu(tester);
      await reviewPause('Opened Cashier Session menu');

      final chaosAction = find.byKey(const ValueKey<String>('session-action-chaos'));
      await pumpUntilFound(tester, chaosAction);
      await tester.tap(chaosAction);
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(StagingChaosCockpitScreen));
      await reviewPause('Screen 06A: Staging Chaos Fault Console');

      final printerJamToggle = find.byKey(
        const ValueKey<String>('chaos-toggle-Jam Printer Post-Approval'),
      );
      await tester.ensureVisible(printerJamToggle);
      await tester.tap(printerJamToggle);
      await tester.pumpAndSettle();
      expect(find.textContaining('1/15 Armed'), findsOneWidget);
      await reviewPause('Armed fault: Jam Printer Post-Approval');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await pumpUntilFound(tester, find.byType(ProductTile));
      await tester.tap(find.byType(ProductTile).first);
      await tester.pumpAndSettle();

      await ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-rail_cash')));
      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byType(CashTenderCalculatorScreen));
      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-quick-chip-0')));
      await tapVisible(tester, find.byKey(const ValueKey<String>('cash-complete-btn')));

      await pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-print-btn')));
      expect(find.textContaining('Printer fault:'), findsOneWidget);
      await reviewPause('Chaos Verified: Payment confirmed & printer fault handled gracefully');

      await tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      await openCashierSessionMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('session-action-chaos')));
      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byType(StagingChaosCockpitScreen));
      await tester.tap(find.byKey(const ValueKey<String>('chaos-clear-all-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('0/15 Armed'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await tester.pumpAndSettle();

      await openCashierSessionMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('session-action-lock')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(TerminalLockModal));
      await reviewPause('Terminal Locked modal active');

      await enterPin(tester, '123456');
      await tapVisible(tester, find.byKey(const ValueKey<String>('terminal-unlock-submit')));
      await pumpUntilFound(tester, find.byType(RegisterScreen));
      await reviewPause('Terminal unlocked cleanly');

      await closeCartSheetIfMobile(tester);
      await openCashierSessionMenu(tester);

      final supervisorAction = find.byKey(const ValueKey<String>('session-action-supervisor'));
      await pumpUntilFound(tester, supervisorAction);
      await tester.tap(supervisorAction);
      await tester.pumpAndSettle();

      final authorizeBtn = find.byKey(const ValueKey<String>('supervisor-authorize-btn'));
      if (authorizeBtn.evaluate().isNotEmpty) {
        await reviewPause('Supervisor Elevation modal: entering supervisor PIN');
        await enterPin(tester, '123456');
        await tapVisible(tester, authorizeBtn);
      }

      await pumpUntilFound(tester, find.byType(SupervisorConsoleScreen));
      await reviewPause('Screen 05: Supervisor Console — Exceptions tab');

      await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-historyReversals')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('history-row-20261201001')), findsOneWidget);
      await reviewPause('Viewed Transaction History');

      await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-endOfDay')));
      await tester.pumpAndSettle();
      await reviewPause('Viewed End of Day Reconciliation tab');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('eod-settle-batch-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('eod-settle-batch-btn')));
      await tester.pumpAndSettle();

      await pumpUntilFound(tester, find.byType(OpenShiftScreen));
      await reviewPause('EOD settled; returned cleanly to Open Shift');
    },
  );
}
