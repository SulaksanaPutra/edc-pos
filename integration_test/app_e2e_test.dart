import 'package:aegistill_mpos/core/ui/primitives/aegis_qr_canvas.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:aegistill_mpos/features/boot_shift/presentation/widgets/terminal_lock_modal.dart';
import 'package:aegistill_mpos/features/chaos_console/presentation/widgets/staging_chaos_cockpit.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/cash_tender_calculator_screen.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/dynamic_qris_execution_screen.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/edc_card_execution_screen.dart';
import 'package:aegistill_mpos/features/payment_execution/presentation/widgets/split_tender_orchestrator_modal.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/screens/pos_register_screen.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/aegis_product_tile.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/calculation_details_popover.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/custom_amount_keypad_pane.dart';
import 'package:aegistill_mpos/features/pos_register/presentation/widgets/held_orders_drawer.dart';
import 'package:aegistill_mpos/features/receipt_offline/presentation/widgets/receipt_confirmed_screen.dart';
import 'package:aegistill_mpos/features/supervisor_console/presentation/widgets/supervisor_console_shell.dart';
import 'package:aegistill_mpos/main_staging.dart' as app;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

const String kBffBaseUrl = String.fromEnvironment('BFF_BASE_URL');

/// Enable human-paced pauses between E2E steps:
/// `--dart-define=HUMAN_REVIEW=true`
const bool kHumanReview = bool.fromEnvironment('HUMAN_REVIEW');

/// Delay in milliseconds per step when [kHumanReview] is enabled:
/// `--dart-define=REVIEW_STEP_MS=1500`
const int kReviewStepMs = int.fromEnvironment('REVIEW_STEP_MS', defaultValue: 1500);

Future<void> _reviewPause(String step) async {
  debugPrint('[E2E] $step');
  if (kHumanReview) {
    await Future<void>.delayed(const Duration(milliseconds: kReviewStepMs));
  }
}

Future<void> _pumpUntilFound(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 15),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      return;
    }
  }
  throw TestFailure('Timed out waiting for $finder');
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await _pumpUntilFound(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    final keyFinder = find.byKey(ValueKey<String>('keypad-digit-$digit')).last;
    await tester.ensureVisible(keyFinder);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(keyFinder);
    await tester.pump(const Duration(milliseconds: 120));
  }
  await tester.pumpAndSettle();
}

/// On handheld widths (< 900dp), opens the bottom cart sheet so cart actions are visible.
Future<void> _ensureCartPanelVisible(WidgetTester tester) async {
  final chargeBtn = find.byKey(const ValueKey<String>('cart-charge-btn'));
  if (chargeBtn.evaluate().isNotEmpty) {
    return;
  }
  final reviewCartBtn = find.byKey(const ValueKey<String>('pos-review-cart-btn'));
  if (reviewCartBtn.evaluate().isNotEmpty) {
    await tester.tap(reviewCartBtn);
    await tester.pumpAndSettle();
    await _pumpUntilFound(tester, chargeBtn);
  }
}

/// On handheld widths (< 900dp), closes the bottom cart sheet if it is open.
Future<void> _closeCartSheetIfMobile(WidgetTester tester) async {
  final reviewCartBtn = find.byKey(const ValueKey<String>('pos-review-cart-btn'));
  final chargeBtn = find.byKey(const ValueKey<String>('cart-charge-btn'));
  if (reviewCartBtn.evaluate().isNotEmpty && chargeBtn.evaluate().isNotEmpty) {
    Navigator.of(tester.element(chargeBtn)).pop();
    await tester.pumpAndSettle();
  }
}

Future<void> _openCashierSessionMenu(WidgetTester tester) async {
  await _pumpUntilFound(tester, find.byType(PosRegisterScreen));
  await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
  await tester.pumpAndSettle();
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Full mPOS Demo E2E: Health -> Open Shift -> Catalog/Keypad/Hold -> Cash/QRIS/Split -> Chaos Printer Fault -> Lock -> Supervisor & EOD',
    (tester) async {
      await app.main();
      await tester.pumpAndSettle();

      // -----------------------------------------------------------------------
      // 1. Boot, Terminal Health Diagnostics (01B) & Open Shift (01A)
      // -----------------------------------------------------------------------
      await _pumpUntilFound(tester, find.byType(OpenShiftScreen));
      await _pumpUntilFound(tester, find.byKey(const ValueKey<String>('operator-dropdown')));
      await _reviewPause('Screen 01A: Open Shift loaded');

      final systemReadyPill = find.text('System Ready');
      if (systemReadyPill.evaluate().isNotEmpty) {
        await tester.tap(systemReadyPill.first);
        await tester.pumpAndSettle();
        await _pumpUntilFound(tester, find.byType(TerminalHealthModal));
        await _reviewPause('Screen 01B: Terminal Health & Pre-Flight Diagnostics');
        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();
      }

      await _enterPin(tester, '123456');
      await _reviewPause('Entered 6-digit operator passcode');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('open-shift-cta')));

      // -----------------------------------------------------------------------
      // 2. POS Register (02A): Catalog, Custom Amount Keypad (02E),
      //    Discount + Tax Breakdown, Hold & Recall Order (02F)
      // -----------------------------------------------------------------------
      await _pumpUntilFound(tester, find.byType(PosRegisterScreen));
      await _pumpUntilFound(tester, find.byType(AegisProductTile));
      await _reviewPause('Screen 02A: POS Register catalog loaded');

      // Add catalog item
      await tester.tap(find.byType(AegisProductTile).first);
      await tester.pumpAndSettle();
      await _reviewPause('Added first catalog item to cart');

      // Switch to Custom Amount Keypad (02E), add preset Rp 10.000, switch back to Catalog
      await tester.tap(find.text('Keypad'));
      await tester.pumpAndSettle();
      await _pumpUntilFound(tester, find.byType(CustomAmountKeypadPane));
      await _reviewPause('Screen 02E: Custom Amount Keypad');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('custom-keypad-preset-10000')));
      await _tapVisible(tester, find.byKey(const ValueKey<String>('custom-keypad-add-btn')));
      await _reviewPause('Added Rp 10.000 custom item to cart');

      await tester.tap(find.text('Catalog'));
      await tester.pumpAndSettle();
      await _pumpUntilFound(tester, find.byType(AegisProductTile));

      // Apply Member 10% discount & inspect PPN 11% Calculation Details
      await _ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-discount-member')));
      await tester.pumpAndSettle();
      await _reviewPause('Applied Member 10% discount');

      await tester.tap(find.byKey(const ValueKey<String>('cart-tax-info-trigger')));
      await tester.pumpAndSettle();
      await _pumpUntilFound(tester, find.byType(CalculationDetailsPopover));
      await _reviewPause('Opened PPN 11% Calculation Details popover');
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      // Hold Order & Resume from Held Orders drawer (02F)
      await tester.tap(find.byKey(const ValueKey<String>('cart-hold-order-btn')));
      await tester.pumpAndSettle();
      await _reviewPause('Parked current order to Held Orders');

      await tester.tap(find.byKey(const ValueKey<String>('cart-held-badge-trigger')));
      await tester.pumpAndSettle();
      await _pumpUntilFound(tester, find.byType(HeldOrdersDrawer));
      await _reviewPause('Screen 02F: Held Orders Drawer');

      await _tapVisible(tester, find.text('Resume Order').first);
      if (find.byType(HeldOrdersDrawer).evaluate().isNotEmpty) {
        final closeDrawer = find.byTooltip('Close');
        if (closeDrawer.evaluate().isNotEmpty) {
          await tester.tap(closeDrawer.last);
        } else {
          Navigator.of(tester.element(find.byType(HeldOrdersDrawer))).pop();
        }
        await tester.pumpAndSettle();
      }
      await _reviewPause('Resumed held order back into cart');

      // -----------------------------------------------------------------------
      // 3. Sale #1 — Cash Payment (03) & Receipt Reprint (04A)
      // -----------------------------------------------------------------------
      await _ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();
      await _reviewPause('Opened Choose Payment Method modal');

      await _pumpUntilFound(tester, find.byKey(const ValueKey<String>('tender-option-cash')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-cash')));
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byType(CashTenderCalculatorScreen));
      await _reviewPause('Screen 03: Cash Tender Calculator');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('cash-quick-chip-0')));
      await _tapVisible(tester, find.byKey(const ValueKey<String>('cash-complete-btn')));

      await _pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.byKey(const ValueKey<String>('receipt-confirmed-hero')), findsOneWidget);
      await _reviewPause('Screen 04A: Cash Payment Confirmed');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('receipt-print-btn')));
      await _reviewPause('Reprinted duplicate receipt');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      // -----------------------------------------------------------------------
      // 4. Sale #2 — Dynamic QRIS / E-Wallet Payment (03B -> 04A)
      // -----------------------------------------------------------------------
      await _pumpUntilFound(tester, find.byType(PosRegisterScreen));
      await _pumpUntilFound(tester, find.byType(AegisProductTile));
      await tester.tap(find.byType(AegisProductTile).first);
      await tester.pumpAndSettle();

      await _ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byKey(const ValueKey<String>('tender-option-qris')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-qris')));
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byType(DynamicQrisExecutionScreen));
      await _pumpUntilFound(tester, find.byType(AegisQrCanvas));
      await _reviewPause('Screen 03B: Dynamic QRIS / E-Wallet Canvas rendered from gateway');

      if (kBffBaseUrl.isNotEmpty) {
        final intentFinder = find.byKey(const ValueKey<String>('qris-intent-id-text'));
        if (intentFinder.evaluate().isNotEmpty) {
          final intentText = (tester.widget<Text>(intentFinder).data ?? '').replaceFirst(
            'Intent: ',
            '',
          );
          if (intentText.isNotEmpty) {
            final dio = Dio()..options.baseUrl = kBffBaseUrl;
            await dio.post<Object?>(
              '/v1/mock/payments/${Uri.encodeComponent(intentText)}/trigger',
              data: <String, Object?>{'state': 'PAID'},
            );
          }
        }
      }

      await _tapVisible(tester, find.byKey(const ValueKey<String>('qris-check-status-btn')));

      await _pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.textContaining('QRIS'), findsOneWidget);
      await _reviewPause('Screen 04A: QRIS Payment Confirmed');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      // -----------------------------------------------------------------------
      // 4b. Sale #2b — EDC Card Payment via SimulatedHalEdcAdapter (03A -> 04A)
      // -----------------------------------------------------------------------
      await _pumpUntilFound(tester, find.byType(PosRegisterScreen));
      await _pumpUntilFound(tester, find.byType(AegisProductTile));
      await tester.tap(find.byType(AegisProductTile).first);
      await tester.pumpAndSettle();

      await _ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byKey(const ValueKey<String>('tender-option-edc')));
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-edc')));
      await tester.pump();

      await _pumpUntilFound(tester, find.byType(EdcCardExecutionScreen));
      await _reviewPause('Screen 03A: EDC Card EMV/NFC Hardware Simulator Streaming');

      await _pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.textContaining('EDC Card'), findsOneWidget);
      await _reviewPause('Screen 04A: EDC Card Payment Confirmed');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      // -----------------------------------------------------------------------
      // 5. Sale #3 — Split Payment across Cash + EDC Card (02B -> 04A)
      // -----------------------------------------------------------------------
      await _pumpUntilFound(tester, find.byType(PosRegisterScreen));
      await _pumpUntilFound(tester, find.byType(AegisProductTile));
      await tester.tap(find.byType(AegisProductTile).first);
      await tester.pumpAndSettle();

      await _ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-split-payment-btn')));
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byType(SplitTenderOrchestratorModal));
      await _reviewPause('Screen 02B: Split-Tender Orchestrator');

      await tester.tap(find.byKey(const ValueKey<String>('add-tender-cash')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('add-tender-edc')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('split-evenly-btn')));
      await tester.pumpAndSettle();
      await _reviewPause('Allocated split evenly across Cash + EDC Card');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('split-lock-and-pay-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('split-lock-and-pay-btn')));
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      expect(find.textContaining('Split Tender'), findsOneWidget);
      await _reviewPause('Screen 04A: Split Payment Confirmed');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      // -----------------------------------------------------------------------
      // 6. Staging Chaos Fault Console (06A) — Arm Printer Jam & Verify Recovery
      // -----------------------------------------------------------------------
      await _openCashierSessionMenu(tester);
      await _reviewPause('Opened Cashier Session menu');

      final chaosAction = find.byKey(const ValueKey<String>('session-action-chaos'));
      await _pumpUntilFound(tester, chaosAction);
      await tester.tap(chaosAction);
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byType(StagingChaosCockpit));
      await _reviewPause('Screen 06A: Staging Chaos Fault Console');

      final printerJamToggle = find.byKey(
        const ValueKey<String>('chaos-toggle-Jam Printer Post-Approval'),
      );
      await tester.ensureVisible(printerJamToggle);
      await tester.tap(printerJamToggle);
      await tester.pumpAndSettle();
      expect(find.textContaining('1/15 Armed'), findsOneWidget);
      await _reviewPause('Armed fault: Jam Printer Post-Approval');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await tester.pumpAndSettle();

      // Run a Cash sale with printer jammed; payment succeeds and reprint surfaces graceful fault
      await _pumpUntilFound(tester, find.byType(PosRegisterScreen));
      await _pumpUntilFound(tester, find.byType(AegisProductTile));
      await tester.tap(find.byType(AegisProductTile).first);
      await tester.pumpAndSettle();

      await _ensureCartPanelVisible(tester);
      await tester.tap(find.byKey(const ValueKey<String>('cart-charge-btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey<String>('tender-option-cash')));
      await tester.pumpAndSettle();
      await _pumpUntilFound(tester, find.byType(CashTenderCalculatorScreen));
      await _tapVisible(tester, find.byKey(const ValueKey<String>('cash-quick-chip-0')));
      await _tapVisible(tester, find.byKey(const ValueKey<String>('cash-complete-btn')));

      await _pumpUntilFound(tester, find.byType(ReceiptConfirmedScreen));
      await _tapVisible(tester, find.byKey(const ValueKey<String>('receipt-print-btn')));
      expect(find.textContaining('Printer fault:'), findsOneWidget);
      await _reviewPause('Chaos Verified: Payment confirmed & printer fault handled gracefully');

      await _tapVisible(tester, find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));

      // Clear Chaos faults
      await _openCashierSessionMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('session-action-chaos')));
      await tester.pumpAndSettle();
      await _pumpUntilFound(tester, find.byType(StagingChaosCockpit));
      await tester.tap(find.byKey(const ValueKey<String>('chaos-clear-all-btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('0/15 Armed'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey<String>('chaos-back-register-btn')));
      await tester.pumpAndSettle();

      // -----------------------------------------------------------------------
      // 7. Terminal Lock & Unlock (02I -> TerminalLockModal)
      // -----------------------------------------------------------------------
      await _openCashierSessionMenu(tester);
      await tester.tap(find.byKey(const ValueKey<String>('session-action-lock')));
      await tester.pumpAndSettle();

      await _pumpUntilFound(tester, find.byType(TerminalLockModal));
      await _reviewPause('Terminal Locked modal active');

      await _enterPin(tester, '123456');
      await _tapVisible(tester, find.byKey(const ValueKey<String>('terminal-unlock-submit')));
      await _pumpUntilFound(tester, find.byType(PosRegisterScreen));
      await _reviewPause('Terminal unlocked cleanly');

      // -----------------------------------------------------------------------
      // 8. Supervisor Console (05): Exceptions, History & EOD Batch Settlement
      // -----------------------------------------------------------------------
      await _closeCartSheetIfMobile(tester);
      await _openCashierSessionMenu(tester);

      final supervisorAction = find.byKey(const ValueKey<String>('session-action-supervisor'));
      await _pumpUntilFound(tester, supervisorAction);
      await tester.tap(supervisorAction);
      await tester.pumpAndSettle();

      final authorizeBtn = find.byKey(const ValueKey<String>('supervisor-authorize-btn'));
      if (authorizeBtn.evaluate().isNotEmpty) {
        await _reviewPause('Supervisor Elevation modal: entering supervisor PIN');
        await _enterPin(tester, '123456');
        await _tapVisible(tester, authorizeBtn);
      }

      await _pumpUntilFound(tester, find.byType(SupervisorConsoleShell));
      await _reviewPause('Screen 05: Supervisor Console — Exceptions tab');

      await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-historyReversals')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('history-row-20261201001')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('history-row-20261201002')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('history-row-20261201003')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('history-row-20261201004')), findsOneWidget);
      await _reviewPause('Viewed Transaction History (Cash, QRIS, Split, Chaos-Verified Cash)');

      await tester.tap(find.byKey(const ValueKey<String>('supervisor-tab-endOfDay')));
      await tester.pumpAndSettle();
      await _reviewPause('Viewed End of Day Reconciliation tab');

      await tester.ensureVisible(find.byKey(const ValueKey<String>('eod-settle-batch-btn')));
      await tester.tap(find.byKey(const ValueKey<String>('eod-settle-batch-btn')));
      await tester.pumpAndSettle();

      // -----------------------------------------------------------------------
      // 9. Back to Open Shift after EOD settlement
      // -----------------------------------------------------------------------
      await _pumpUntilFound(tester, find.byType(OpenShiftScreen));
      await _reviewPause('EOD settled; returned cleanly to Open Shift');
    },
  );
}
