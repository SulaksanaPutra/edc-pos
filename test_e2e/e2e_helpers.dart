import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';
import 'package:pos/main_staging.dart' as app;

const String kBffBaseUrl = String.fromEnvironment('BFF_BASE_URL');

const String kSimulatorUrl = String.fromEnvironment(
  'HARDWARE_SIM_URL',
  defaultValue: 'http://localhost:3002',
);

const String kDemoPin = '123456';

const List<String> kSplitProducts = <String>['Kintamani Natural 250g', 'Oat Latte'];

final Dio _simulator = Dio(BaseOptions(baseUrl: kSimulatorUrl));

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

Future<Map<String, Object?>> readSimulatorState() async {
  final response = await _simulator.get<Map<String, Object?>>('/__sim/state');
  return response.data!;
}

Future<Map<String, Object?>> readCardTerminal() async =>
    (await readSimulatorState())['edc']! as Map<String, Object?>;

Future<int> readCardBalanceMinor() async {
  final controls = (await readSimulatorState())['controls']! as Map<String, Object?>;
  return controls['cardBalanceMinor']! as int;
}

Future<List<String>> readLastPrintedReceipt() async {
  final printer = (await readSimulatorState())['printer']! as Map<String, Object?>;
  final receipts = printer['receipts']! as List<Object?>;
  if (receipts.isEmpty) {
    return const <String>[];
  }
  final receipt = receipts.first! as Map<String, Object?>;
  return (receipt['contentLines']! as List<Object?>).cast<String>();
}

Future<void> resetSimulator({required int cardBalanceMinor}) async {
  await _simulator.post<Object?>(
    '/__sim/controls',
    data: <String, Object?>{
      'bffOnline': true,
      'bffLatencyMs': 0,
      'bffForceError': '',
      'edcOnline': true,
      'edcAutoMode': 'manual',
      'cardBalanceMinor': cardBalanceMinor,
      'cardUnlimited': false,
      'cardStatus': 'active',
      'cardTapBehavior': 'normal',
      'printerOnline': true,
      'printerStatus': 'PAPER_OK',
    },
  );
  await _simulator.post<Object?>(
    '/__sim/edc/action',
    data: const <String, Object?>{'action': 'reset'},
  );
  await _simulator.post<Object?>('/__sim/printer/clear');
}

Future<void> tapCardOnTerminal(WidgetTester tester, {required int amountMinor}) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 200));
    final sale = (await readCardTerminal())['activeSale'] as Map<String, Object?>?;
    if (sale != null) {
      expect(sale['amountMinor'], amountMinor, reason: 'Amount asked by the card terminal');
      await _simulator.post<Object?>(
        '/__sim/edc/action',
        data: const <String, Object?>{'action': 'tap_card'},
      );
      return;
    }
  }
  throw TestFailure('The card terminal never asked for a card');
}

Future<void> disconnectCardTerminal(WidgetTester tester) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 200));
    if ((await readCardTerminal())['activeSale'] != null) {
      await _simulator.post<Object?>(
        '/__sim/controls',
        data: const <String, Object?>{'edcOnline': false},
      );
      return;
    }
  }
  throw TestFailure('The card terminal never asked for a card');
}

Future<void> addProducts(WidgetTester tester) async {
  final catalog = find
      .ancestor(of: find.byType(ProductTile).first, matching: find.byType(Scrollable))
      .first;
  for (final name in kSplitProducts) {
    final tile = find.byWidgetPredicate(
      (widget) => widget is ProductTile && widget.item.name == name,
    );
    await tester.scrollUntilVisible(tile, 200, scrollable: catalog);
    await tapVisible(tester, tile);
  }
}

Future<void> addCashPayment(WidgetTester tester, int amountMinor) async {
  final backspace = find.byKey(const ValueKey<String>('keypad-backspace'));
  for (var i = 0; i < 6; i++) {
    await tapVisible(tester, backspace);
  }
  for (final digit in amountMinor.toString().split('')) {
    await tapVisible(tester, find.byKey(ValueKey<String>('keypad-digit-$digit')));
  }
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-add-btn')));
}

Future<void> addRemainingOnCard(WidgetTester tester, String cardLabel) async {
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-method-select-cash')));
  await tapVisible(tester, find.text(cardLabel).last);
  await pumpUntilFound(tester, find.byKey(const ValueKey<String>('split-method-select-edcCard')));
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-add-btn')));
}

Future<void> signInAsStaff(WidgetTester tester) async {
  final storeName = find.byKey(const ValueKey<String>('self-checkout-staff-longpress'));
  await pumpUntilFound(tester, storeName, timeout: const Duration(seconds: 30));
  await tester.pumpAndSettle();
  await tester.longPress(storeName);
  final authorize = find.byKey(const ValueKey<String>('supervisor-authorize-btn'));
  await pumpUntilFound(tester, authorize);
  await tester.pumpAndSettle();
  await enterPin(tester, kDemoPin);
  await tapVisible(tester, authorize);
}

Future<void> launchAndOpenShift(WidgetTester tester, {bool inspectHealthModal = false}) async {
  await app.main();
  await signInAsStaff(tester);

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

  final loginButton = find.byKey(const ValueKey<String>('open-shift-login-cta'));
  if (loginButton.evaluate().isNotEmpty) {
    await tapVisible(tester, loginButton);
  }
  await pumpUntilFound(tester, find.byKey(const ValueKey<String>('keypad-digit-1')));
  await enterPin(tester, kDemoPin);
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
