import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';
import 'package:pos/main_staging.dart' as app;

const String kBffBaseUrl = String.fromEnvironment('BFF_BASE_URL');

const bool kHumanReview = bool.fromEnvironment('HUMAN_REVIEW');

const int kReviewStepMs = int.fromEnvironment('REVIEW_STEP_MS', defaultValue: 1500);

Future<void> reviewPause(String step) async {
  debugPrint('[E2E] $step');
  if (kHumanReview) {
    await Future<void>.delayed(const Duration(milliseconds: kReviewStepMs));
  }
}

Future<void> pumpUntilFound(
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

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await pumpUntilFound(tester, finder);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    final keyFinder = find.byKey(ValueKey<String>('keypad-digit-$digit')).last;
    await tester.ensureVisible(keyFinder);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(keyFinder);
    await tester.pump(const Duration(milliseconds: 120));
  }
  await tester.pumpAndSettle();
}

Future<void> launchAndOpenShift(WidgetTester tester, {bool inspectHealthModal = false}) async {
  await app.main();
  await tester.pumpAndSettle();

  await pumpUntilFound(tester, find.byType(OpenShiftScreen));
  await pumpUntilFound(tester, find.byKey(const ValueKey<String>('operator-dropdown')));
  await reviewPause('Screen 01A: Open Shift loaded');

  if (inspectHealthModal) {
    final systemReadyPill = find.text('System Ready');
    if (systemReadyPill.evaluate().isNotEmpty) {
      await tester.tap(systemReadyPill.first);
      await tester.pumpAndSettle();
      await pumpUntilFound(tester, find.byType(TerminalHealthModal));
      await reviewPause('Screen 01B: Terminal Health & Pre-Flight Diagnostics');
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
    }
  }

  await enterPin(tester, '123456');
  await reviewPause('Entered 6-digit operator passcode');

  await tapVisible(tester, find.byKey(const ValueKey<String>('open-shift-cta')));

  await pumpUntilFound(tester, find.byType(RegisterScreen));
  await pumpUntilFound(tester, find.byType(ProductTile));
  await reviewPause('Screen 02A: POS Register catalog loaded');
}

Future<void> ensureCartPanelVisible(WidgetTester tester) async {
  final chargeBtn = find.byKey(const ValueKey<String>('cart-charge-btn'));
  if (chargeBtn.evaluate().isNotEmpty) {
    return;
  }
  final reviewCartBtn = find.byKey(const ValueKey<String>('pos-review-cart-btn'));
  if (reviewCartBtn.evaluate().isNotEmpty) {
    await tester.tap(reviewCartBtn);
    await tester.pumpAndSettle();
    await pumpUntilFound(tester, chargeBtn);
  }
}

Future<void> closeCartSheetIfMobile(WidgetTester tester) async {
  final reviewCartBtn = find.byKey(const ValueKey<String>('pos-review-cart-btn'));
  final chargeBtn = find.byKey(const ValueKey<String>('cart-charge-btn'));
  if (reviewCartBtn.evaluate().isNotEmpty && chargeBtn.evaluate().isNotEmpty) {
    Navigator.of(tester.element(chargeBtn)).pop();
    await tester.pumpAndSettle();
  }
}

Future<void> openCashierSessionMenu(WidgetTester tester) async {
  await pumpUntilFound(tester, find.byType(RegisterScreen));
  await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
  await tester.pumpAndSettle();
}
