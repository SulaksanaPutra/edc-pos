import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pos/core/ui/primitives/pos_currency_text.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/boot_shift/presentation/widgets/terminal_health_modal.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/cart_line_row.dart';
import 'package:pos/features/register/presentation/widgets/held_orders_drawer.dart';
import 'package:pos/features/register/presentation/widgets/product_tile.dart';
import 'package:pos/features/supervisor_console/presentation/widgets/cash_drawer_count_card.dart';
import 'package:pos/main_staging.dart' as app;

const String kSimulatorUrl = String.fromEnvironment(
  'HARDWARE_SIM_URL',
  defaultValue: 'http://localhost:3002',
);

const String kTenantId = String.fromEnvironment('TENANT_ID');

const String kDemoPin = '123456';

const Size kTabletLandscape = Size(1180, 820);

const Size kTabletPortrait = Size(820, 1180);

const Size kPhonePortrait = Size(390, 844);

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

void requireStore(String tenantId) {
  if (kTenantId != tenantId) {
    throw TestFailure('This test needs TENANT_ID=$tenantId, but it is "$kTenantId"');
  }
}

Future<void> settle(WidgetTester tester) async {
  for (var frame = 0; frame < 30; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
    if (frame >= 3 && !tester.binding.hasScheduledFrame) {
      return;
    }
  }
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await pumpUntilFound(tester, finder);
  await tester.ensureVisible(finder);
  await settle(tester);
  await tester.tap(finder);
  await settle(tester);
}

Future<void> tapKey(WidgetTester tester, String key) =>
    tapVisible(tester, find.byKey(ValueKey<String>(key)));

Future<void> turnScreen(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size * tester.view.devicePixelRatio;
  await tester.binding.setSurfaceSize(size);
  addTearDown(() async {
    tester.view.resetPhysicalSize();
    await tester.binding.setSurfaceSize(null);
  });
  await settle(tester);
}

Future<void> enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    final keyFinder = find.byKey(ValueKey<String>('keypad-digit-$digit')).last;
    await tester.ensureVisible(keyFinder);
    await tester.pump(const Duration(milliseconds: 80));
    await tester.tap(keyFinder);
    await tester.pump(const Duration(milliseconds: 120));
  }
  await settle(tester);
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

Future<void> setPrinterHasPaper({required bool hasPaper}) => _simulator.post<Object?>(
  '/__sim/controls',
  data: <String, Object?>{'printerStatus': hasPaper ? 'PAPER_OK' : 'PAPER_OUT'},
);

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
  await _simulator.post<Object?>(
    '/__sim/edc/action',
    data: const <String, Object?>{'action': 'new-batch'},
  );
  await _simulator.post<Object?>('/__sim/printer/clear');
}

Future<void> tapCard() => _simulator.post<Object?>(
  '/__sim/edc/action',
  data: const <String, Object?>{'action': 'tap_card'},
  options: Options(validateStatus: (_) => true),
);

Future<int> waitForCardRequest(WidgetTester tester) async {
  final deadline = DateTime.now().add(const Duration(seconds: 15));
  while (DateTime.now().isBefore(deadline)) {
    await tester.pump(const Duration(milliseconds: 200));
    final sale = (await readCardTerminal())['activeSale'] as Map<String, Object?>?;
    if (sale != null) {
      return sale['amountMinor']! as int;
    }
  }
  throw TestFailure('The card terminal never asked for a card');
}

Future<void> tapCardOnTerminal(WidgetTester tester, {required int amountMinor}) async {
  expect(
    await waitForCardRequest(tester),
    amountMinor,
    reason: 'Amount asked by the card terminal',
  );
  await tapCard();
}

Future<void> disconnectCardTerminal(WidgetTester tester) async {
  await waitForCardRequest(tester);
  await _simulator.post<Object?>(
    '/__sim/controls',
    data: const <String, Object?>{'edcOnline': false},
  );
}

Future<List<String>> readRequestLog() async {
  final logs = (await readSimulatorState())['logs']! as List<Object?>;
  return <String>[
    for (final entry in logs.cast<Map<String, Object?>>()) '${entry['method']} ${entry['path']}',
  ];
}

Future<String> tryToPayLatestCode() async {
  final latest = ((await readSimulatorState())['intents']! as List<Object?>)
      .cast<Map<String, Object?>>()
      .firstWhere((intent) => intent['tenderType'] == 'qris');
  final codeId = latest['gatewayIntentId'];
  await _simulator.post<Object?>(
    '/v1/mock/payments/$codeId/trigger',
    data: const <String, Object?>{'state': 'PAID'},
  );
  final status = await _simulator.get<Map<String, Object?>>('/v1/payments/$codeId/status');
  return status.data!['state']! as String;
}

Future<int> readLatestQrisAmountMinor() async =>
    ((await readSimulatorState())['intents']! as List<Object?>)
            .cast<Map<String, Object?>>()
            .firstWhere((intent) => intent['tenderType'] == 'qris')['amountMinor']!
        as int;

Future<void> payQris(WidgetTester tester) async {
  final intents = ((await readSimulatorState())['intents']! as List<Object?>)
      .cast<Map<String, Object?>>();
  final pending = intents.firstWhere(
    (intent) => intent['tenderType'] == 'qris' && intent['state'] == 'PENDING',
  );
  await _simulator.post<Object?>(
    '/v1/mock/payments/${pending['gatewayIntentId']}/trigger',
    data: const <String, Object?>{'state': 'PAID'},
  );
  await tapKey(tester, 'qris-check-status-btn');
}

Future<Map<String, Object?>> readResellerSale(String resellerCode, String bookingCode) async {
  final session = await _simulator.post<Map<String, Object?>>(
    '/v1/resellers/sessions',
    data: <String, Object?>{'resellerCode': resellerCode, 'pin': kDemoPin},
  );
  final sales = await _simulator.get<Map<String, Object?>>(
    '/v1/resellers/${session.data!['resellerId']}/sales',
    options: Options(
      headers: <String, Object?>{'Authorization': 'Bearer ${session.data!['accessToken']}'},
    ),
  );
  return (sales.data!['sales']! as List<Object?>).cast<Map<String, Object?>>().singleWhere(
    (sale) => sale['bookingCode'] == bookingCode,
  );
}

Future<void> clearRequestLog() => _simulator.post<Object?>('/__sim/logs/clear');

Future<void> addProduct(WidgetTester tester, String name) async {
  await pumpUntilFound(tester, find.byType(ProductTile));
  final catalog = find
      .ancestor(of: find.byType(ProductTile).first, matching: find.byType(Scrollable))
      .first;
  final tile = find.byWidgetPredicate(
    (widget) => widget is ProductTile && widget.item.name == name,
  );
  await tester.scrollUntilVisible(tile, 200, scrollable: catalog);
  await tapVisible(tester, tile);
}

Future<void> addProducts(WidgetTester tester) async {
  for (final name in kSplitProducts) {
    await addProduct(tester, name);
  }
}

int readCartTotalMinor(WidgetTester tester) => tester
    .widget<PosCurrencyText>(find.byKey(const ValueKey<String>('cart-total-amount')))
    .amountMinor;

Map<String, int> readCartLines(WidgetTester tester) => <String, int>{
  for (final row in tester.widgetList<CartLineRow>(find.byType(CartLineRow)))
    row.lineItem.name: row.lineItem.quantity,
};

Future<void> choosePaymentMethod(WidgetTester tester, String railId) async {
  await ensureCartPanelVisible(tester);
  await tapKey(tester, 'cart-charge-btn');
  await tapKey(tester, 'tender-option-$railId');
}

Future<void> applyCoupon(WidgetTester tester, String code) async {
  final input = find.byKey(const ValueKey<String>('cart-coupon-input'));
  if (input.evaluate().isEmpty) {
    await tapKey(tester, 'cart-coupon-open-modal-btn');
    await pumpUntilFound(tester, input);
  }
  final editable = find.descendant(of: input, matching: find.byType(EditableText));
  await tapVisible(tester, input);
  await tester.enterText(editable, code);
  await settle(tester);
  expect(tester.widget<EditableText>(editable).controller.text, code);
  await tapKey(tester, 'cart-coupon-apply-btn');
  await tester.pump(const Duration(seconds: 1));
  await settle(tester);
}

Future<void> resumeFirstHeldOrder(WidgetTester tester) async {
  await tapKey(tester, 'cart-held-badge-trigger');
  await pumpUntilFound(tester, find.byType(HeldOrdersDrawer));
  final resume = find.text('Resume Order');
  await pumpUntilFound(tester, resume);
  await tapVisible(tester, resume.first);
  await tester.pump(const Duration(seconds: 1));
  await settle(tester);
}

Future<void> addSplitAmount(WidgetTester tester, int amountMinor) async {
  final backspace = find.byKey(const ValueKey<String>('keypad-backspace'));
  for (var i = 0; i < 6; i++) {
    await tapVisible(tester, backspace);
  }
  for (final digit in amountMinor.toString().split('')) {
    await tapVisible(tester, find.byKey(ValueKey<String>('keypad-digit-$digit')));
  }
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-add-btn')));
}

Future<void> addRemainingOnCard(WidgetTester tester, String cardLabel) =>
    addRemaining(tester, from: TenderType.cash, to: TenderType.edcCard, label: cardLabel);

Future<void> addRemaining(
  WidgetTester tester, {
  required TenderType from,
  required TenderType to,
  required String label,
}) async {
  await selectSplitMethod(tester, from: from, to: to, label: label);
  await tapVisible(tester, find.byKey(const ValueKey<String>('split-add-btn')));
}

Future<void> selectSplitMethod(
  WidgetTester tester, {
  required TenderType from,
  required TenderType to,
  required String label,
}) async {
  await tapVisible(tester, find.byKey(ValueKey<String>('split-method-select-${from.name}')));
  final option = find.text(label);
  await pumpUntilFound(tester, option);
  await tapVisible(tester, option.last);
  await pumpUntilFound(tester, find.byKey(ValueKey<String>('split-method-select-${to.name}')));
}

Future<void> signInAsStaff(WidgetTester tester) async {
  final storeName = find.byKey(const ValueKey<String>('self-checkout-staff-longpress'));
  await pumpUntilFound(tester, storeName, timeout: const Duration(seconds: 30));
  await settle(tester);
  await tester.longPress(storeName);
  final authorize = find.byKey(const ValueKey<String>('supervisor-authorize-btn'));
  await pumpUntilFound(tester, authorize);
  await settle(tester);
  await enterPin(tester, kDemoPin);
  await tapVisible(tester, authorize);
}

Future<void> launchAsGuest(WidgetTester tester, {Size? screen}) async {
  if (screen != null) {
    await turnScreen(tester, screen);
  }
  await app.main();
  await pumpUntilFound(tester, find.byType(ProductTile), timeout: const Duration(seconds: 30));
  await settle(tester);
}

Future<void> launchAndOpenShift(WidgetTester tester, {bool inspectHealthModal = false}) async {
  await app.main();
  await GetIt.instance<LanguageSession>().selectForTerminal(AppLanguage.english);
  await signInAsStaff(tester);

  await pumpUntilFound(tester, find.byType(OpenShiftScreen));
  await pumpUntilFound(tester, find.byKey(const ValueKey<String>('operator-dropdown')));
  await reviewPause('Screen 01A: Open Shift loaded');

  if (inspectHealthModal) {
    final systemReadyPill = find.text('System Ready');
    if (systemReadyPill.evaluate().isNotEmpty) {
      await tester.tap(systemReadyPill.first);
      await settle(tester);
      await pumpUntilFound(tester, find.byType(TerminalHealthModal));
      await reviewPause('Screen 01B: Terminal Health & Pre-Flight Diagnostics');
      await tester.tap(find.text('Done'));
      await settle(tester);
    }
  }

  await logInAndOpenShift(tester);
}

Future<void> logInAndOpenShift(WidgetTester tester) async {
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
    await settle(tester);
    await pumpUntilFound(tester, chargeBtn);
  }
}

Future<void> closeCartSheetIfMobile(WidgetTester tester) async {
  final reviewCartBtn = find.byKey(const ValueKey<String>('pos-review-cart-btn'));
  final chargeBtn = find.byKey(const ValueKey<String>('cart-charge-btn'));
  if (reviewCartBtn.evaluate().isNotEmpty && chargeBtn.evaluate().isNotEmpty) {
    Navigator.of(tester.element(chargeBtn)).pop();
    await settle(tester);
  }
}

Future<void> openCashierSessionMenu(WidgetTester tester) async {
  await pumpUntilFound(tester, find.byType(RegisterScreen));
  await tester.tap(find.byIcon(LucideIcons.chevronDown).first);
  await settle(tester);
}

Future<void> openEndOfDay(WidgetTester tester) async {
  await closeCartSheetIfMobile(tester);
  await openCashierSessionMenu(tester);
  await tapKey(tester, 'session-action-supervisor');
  await pumpUntilFound(tester, find.byKey(const ValueKey<String>('supervisor-authorize-btn')));
  await enterPin(tester, '123456');
  await tapKey(tester, 'supervisor-authorize-btn');
  await tapKey(tester, 'supervisor-tab-endOfDay');
  await pumpUntilFound(tester, find.byType(CashDrawerCountCard));
}

Future<void> countExpectedCash(WidgetTester tester) async {
  final expected = tester
      .widget<CashDrawerCountCard>(find.byType(CashDrawerCountCard))
      .expectedCash;
  await tapKey(tester, 'eod-count-cash-btn');
  for (final digit in '${expected.minor}'.split('')) {
    await tapKey(tester, 'keypad-digit-$digit');
  }
  await tapKey(tester, 'eod-counted-cash-apply');
  await pumpUntilFound(tester, find.text('Totals Match'));
}
