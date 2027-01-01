import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/tenants/pos_tenant_module.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/ui/primitives/pos_select_field.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/boot_shift/presentation/screens/open_shift_screen.dart';
import 'package:pos/features/receipt_offline/presentation/screens/receipt_confirmed_screen.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/features/register/presentation/widgets/cart_line_row.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_bloc.dart';
import 'package:pos/features/reseller/presentation/screens/reseller_sales_screen.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_created_modal.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_form_modal.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_payment_plan_field.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_sign_in_modal.dart';
import 'package:pos/features/supervisor_console/presentation/screens/supervisor_console_screen.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/default/default_module.dart';
import 'package:pos/tenants/lumina/lumina_module.dart';

import '../unit/support/store_money_fixtures.dart';
import '../unit/support/stub_bff.dart';

const Operator _cashier = Operator(
  id: 'OP-1',
  displayName: 'Test Cashier',
  shortName: 'Cashier',
  role: OperatorRole.staff,
  pinHash: 'sha256:staff_demo',
);

const CatalogItem _tour = CatalogItem(
  id: 'tour-1',
  sku: 'TOUR-1',
  name: 'Sunrise Walk',
  categoryId: 'tours',
  categoryName: 'Tours',
  unitPriceMinor: Money(150000, idr),
);

typedef _App = ({GoRouter router, PosDatabase db, GetIt locator, _Backend backend});

final class _Backend {
  late final StubBff bff = StubBff(_reply);
  String paymentState = 'PENDING';
  bool canCreateBooking = true;

  int count(String path) => bff.requests.where((request) => request.path == path).length;

  Object? sent(String path) => bff.requests.firstWhere((request) => request.path == path).data;

  StubReply? _reply(RequestOptions options) {
    final data = options.data;
    final path = options.path;
    if (path == '/v1/resellers/bookings') {
      final total = (data as Map<String, Object?>)['totalAmountMinor']! as int;
      final paid = data['dueNowMinor']! as int;
      return canCreateBooking
          ? (
              statusCode: 201,
              body: <String, Object?>{
                'bookingCode': 'BK-TEST',
                'guestName': 'Test Customer',
                'totalAmountMinor': total,
                'paidAmountMinor': paid,
                'remainingBalanceMinor': total - paid,
                'status': paid == total
                    ? 'paid'
                    : paid == 0
                    ? 'pending_payment'
                    : 'deposit_paid',
              },
            )
          : null;
    }
    if (path.startsWith('/v1/payments/')) {
      if (path.endsWith('/void')) {
        paymentState = 'REVERSED';
      }
      return (
        statusCode: 200,
        body: <String, Object?>{
          'state': paymentState,
          'serverEventSeq': paymentState == 'PENDING' ? 1 : 2,
          'gatewayIntentId': 'qris-1',
          'qrPayload': 'QR-TEST',
        },
      );
    }
    final isCorrect = data is Map<String, Object?> && data['pin'] == '123456';
    return isCorrect
        ? (
            statusCode: 201,
            body: <String, Object?>{
              'accessToken': 'token-1',
              'resellerId': 'reseller-01',
              'displayName': 'Test Reseller',
              'shortName': 'Reseller T',
            },
          )
        : (statusCode: 401, body: <String, Object?>{});
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<_App> _pumpBoot(
  WidgetTester tester, {
  PosTenantModule tenant = DefaultModule.instance,
  Size size = const Size(1180, 820),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final sl = GetIt.asNewInstance();
  final db = PosDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await seedStore(
    db,
    operators: const <Operator>[_cashier],
    catalogItems: const <CatalogItem>[_tour],
  );
  final backend = _Backend();
  await registerStagingDependencies(
    tenant: tenant,
    locator: sl,
    databaseOverride: db,
    bffDioOverride: backend.bff.dio,
    deferInitialSync: true,
  );
  final router = createPosRouter(
    navGuard: sl<PaymentNavGuard>(),
    environmentLabel: 'STAGING',
    chaosEnabled: false,
    locator: sl,
  );
  await tester.pumpWidget(
    PosApp(
      router: router,
      environmentLabel: 'STAGING',
      chaosEnabled: false,
      sessionContext: sl<SessionContext>(),
      languageSession: sl<LanguageSession>(),
      masterDataSync: sl<MasterDataSyncPort>(),
      copy: tenant.profile.copy,
    ),
  );
  await _settle(tester);
  return (router: router, db: db, locator: sl, backend: backend);
}

Finder _key(String value) => find.byKey(ValueKey<String>(value));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await _settle(tester);
}

Future<void> _signIn(WidgetTester tester, {String pin = '123456'}) async {
  await _tap(tester, _key('reseller-sign-in-cta'));
  await tester.enterText(
    find.descendant(of: _key('reseller-code-input'), matching: find.byType(TextField)),
    'RS-001',
  );
  await _enterPin(tester, pin);
}

Future<void> _enterPin(WidgetTester tester, String pin) async {
  for (final digit in pin.split('')) {
    await tester.tap(
      find.descendant(of: find.byType(ResellerSignInModal), matching: _key('keypad-digit-$digit')),
    );
    await tester.pump();
  }
  await _tap(tester, _key('reseller-sign-in-submit'));
}

Future<void> _fillBookingTime(WidgetTester tester) async {
  final day = tester.widget<PosSelectField<DateTime>>(_key('reseller-booking-day'));
  day.onChanged!(day.options[1].value);
  tester.widget<PosSelectField<int>>(_key('reseller-booking-time')).onChanged!(9 * 60);
  await _settle(tester);
}

Future<void> _startQrPayment(WidgetTester tester) async {
  await _openBookingForm(tester);
  await _tap(tester, _key('reseller-booking-continue'));
  await _tap(tester, _key('tender-option-rail_qris'));
}

Future<void> _openBookingForm(WidgetTester tester) async {
  await _signIn(tester);
  await _tap(tester, find.text('Sunrise Walk').first);
  await _tap(tester, _key('cart-charge-btn'));
  await tester.enterText(_key('reseller-booking-name'), 'Test Customer');
  await _fillBookingTime(tester);
}

void main() {
  testWidgets('a reseller signs in and out without a shift or a cash float', (tester) async {
    final app = await _pumpBoot(tester);

    await _signIn(tester);
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.textContaining('Reseller: Reseller T'), findsOneWidget);
    expect(find.textContaining('Cashier:'), findsNothing);
    expect(find.textContaining('custom amount'), findsNothing);
    expect(await WalDao(app.db).getActiveShift(), isNull);

    await _tap(tester, find.textContaining('Reseller T'));
    expect(find.text('Test Reseller'), findsOneWidget);
    expect(_key('session-action-lock'), findsNothing);
    expect(_key('session-action-supervisor'), findsNothing);
    expect(_key('session-action-diagnostics'), findsNothing);

    await _tap(tester, _key('session-action-reseller-sign-out'));
    expect(find.byType(OpenShiftScreen), findsOneWidget);
    expect(app.locator<SessionContext>().activeOperator, isNull);
  });

  testWidgets('the cart works, but store-only actions are hidden', (tester) async {
    final app = await _pumpBoot(tester);
    await _signIn(tester);

    await _tap(tester, find.text('Sunrise Walk').first);
    expect(tester.widget<RegisterScreen>(find.byType(RegisterScreen)).allowSplitPayment, isFalse);
    expect(_key('cart-split-payment-btn'), findsNothing);
    expect(_key('cart-hold-order-btn'), findsNothing);
    expect(_key('cart-held-badge-trigger'), findsNothing);
    expect(_key('pos-keypad-slot'), findsNothing);

    await _tap(tester, _key('cart-charge-btn'));
    expect(find.byType(ResellerBookingFormModal), findsOneWidget);
    await tester.enterText(_key('reseller-booking-name'), 'Test Customer');
    await _tap(tester, find.byTooltip('Close'));
    expect(_key('tender-option-rail_qris'), findsNothing);

    await _tap(tester, _key('cart-charge-btn'));
    expect(find.text('Test Customer'), findsOneWidget);
    await _fillBookingTime(tester);
    await _tap(tester, _key('reseller-booking-continue'));
    expect(_key('tender-option-rail_qris'), findsOneWidget);
    expect(_key('tender-option-rail_virtual_account'), findsOneWidget);
    expect(_key('tender-option-rail_cash'), findsNothing);
    expect(_key('tender-option-rail_edc_card'), findsNothing);

    app.router.go(Routes.supervisor);
    await _settle(tester);
    expect(find.byType(SupervisorConsoleScreen), findsNothing);
  });

  testWidgets('a reseller cannot sign in until the store sends its booking hours', (tester) async {
    final app = await _pumpBoot(tester);
    await seedStore(
      app.db,
      config: TerminalConfig.fromJson(idrTerminalConfig.toJson()..remove('bookingHours')),
    );

    await _tap(tester, _key('reseller-sign-in-cta'));
    expect(find.byType(ResellerSignInModal), findsNothing);
    expect(find.textContaining('Store settings are not loaded yet'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
    await _settle(tester);
  });

  testWidgets('a wrong PIN is refused, clears the PIN, and can be tried again', (tester) async {
    await _pumpBoot(tester, size: const Size(390, 844));

    await _signIn(tester, pin: '000000');
    expect(find.text('The reseller code or PIN is not correct.'), findsOneWidget);
    expect(find.byType(RegisterScreen), findsNothing);

    await _enterPin(tester, '123456');
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a reseller who signed in before is not in the cashier list', (tester) async {
    await _pumpBoot(tester);
    await _signIn(tester);
    await _tap(tester, find.textContaining('Reseller T'));
    await _tap(tester, _key('session-action-reseller-sign-out'));

    await _tap(tester, _key('operator-dropdown'));
    expect(find.text('Test Cashier'), findsWidgets);
    expect(find.text('Test Reseller'), findsNothing);
  });

  testWidgets('the sign-in is shown in Indonesian', (tester) async {
    final app = await _pumpBoot(tester);
    app.locator<LanguageSession>().selectForGuest(AppLanguage.indonesian);
    await _settle(tester);

    expect(find.text('Lanjut sebagai Reseller'), findsOneWidget);
    await _tap(tester, _key('reseller-sign-in-cta'));
    expect(find.text('Masuk Reseller'), findsOneWidget);
    expect(find.text('Kode reseller'), findsOneWidget);
  });

  testWidgets('the lumina store does not offer reseller sign-in', (tester) async {
    await _pumpBoot(tester, tenant: LuminaModule.instance);

    expect(_key('guest-self-checkout-cta'), findsOneWidget);
    expect(_key('reseller-sign-in-cta'), findsNothing);
  });

  testWidgets('a paid sale shows the booking code, customer and time', (tester) async {
    final app = await _pumpBoot(tester);
    await _startQrPayment(tester);
    expect(app.backend.sent('/v1/payments/authorize'), containsPair('resellerId', 'reseller-01'));
    expect(app.backend.count('/v1/resellers/bookings'), 0);

    app.backend.paymentState = 'PAID';
    await tester.pump(const Duration(seconds: 3));
    await _settle(tester);
    expect(find.byType(ReceiptConfirmedScreen), findsOneWidget);
    expect(find.text('BK-TEST'), findsOneWidget);
    expect(find.text('Test Customer'), findsOneWidget);
    expect(find.textContaining('09:00'), findsOneWidget);
    expect(app.backend.count('/v1/resellers/bookings'), 1);
    expect(tester.takeException(), isNull);

    await _tap(tester, _key('receipt-start-new-sale-btn'));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(app.backend.count('/v1/resellers/bookings'), 1);
  });

  testWidgets('the chosen part is charged now, and a cancelled payment does not change the cart', (
    tester,
  ) async {
    final app = await _pumpBoot(tester);
    await _openBookingForm(tester);
    await _tap(tester, _key('reseller-plan-partial'));
    final bloc = tester
        .element(find.byType(ResellerPaymentPlanField))
        .read<ResellerBookingFormBloc>();
    final total = bloc.totalMinor.minor;
    await tester.enterText(_key('reseller-part-amount'), '40000');
    await _settle(tester);
    await _tap(tester, _key('reseller-booking-continue'));
    await _tap(tester, _key('tender-option-rail_qris'));
    expect(app.backend.sent('/v1/payments/authorize'), containsPair('amountMinor', 40000));

    await _tap(tester, _key('qris-cancel-btn'));
    await _tap(tester, _key('cart-charge-btn'));
    final reopened = tester
        .element(find.byType(ResellerPaymentPlanField))
        .read<ResellerBookingFormBloc>();
    expect(reopened.totalMinor.minor, total);
    expect(reopened.state.draft.paymentPlan, ResellerPaymentPlan.partial);
    expect(reopened.state.draft.partAmountMinor?.minor, 40000);
    expect(find.text('40.000'), findsOneWidget);
  });

  testWidgets('a partly paid sale shows what is left to pay', (tester) async {
    final app = await _pumpBoot(tester);
    await _openBookingForm(tester);
    await _tap(tester, _key('reseller-plan-partial'));
    await _tap(tester, _key('reseller-booking-continue'));
    await _tap(tester, _key('tender-option-rail_qris'));
    app.backend.paymentState = 'PAID';
    await tester.pump(const Duration(seconds: 3));
    await _settle(tester);

    expect(app.backend.sent('/v1/resellers/bookings'), containsPair('paymentPlan', 'partial'));
    expect(find.text('BK-TEST'), findsOneWidget);
    expect(_key('reseller-balance-due'), findsOneWidget);
  });

  testWidgets('pay at check-in creates the booking without a payment', (tester) async {
    final app = await _pumpBoot(tester);
    await _openBookingForm(tester);
    await _tap(tester, _key('reseller-plan-at_check_in'));
    await _tap(tester, _key('reseller-booking-continue'));

    expect(find.byType(ResellerBookingCreatedModal), findsOneWidget);
    expect(find.text('BK-TEST'), findsOneWidget);
    expect(app.backend.count('/v1/payments/authorize'), 0);
    expect(app.backend.count('/v1/resellers/bookings'), 1);

    await _tap(tester, _key('reseller-booking-created-done'));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(CartLineRow), findsNothing);
  });

  testWidgets('a cancelled payment creates no booking', (tester) async {
    final app = await _pumpBoot(tester);
    await _startQrPayment(tester);

    await _tap(tester, _key('qris-cancel-btn'));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(app.backend.count('/v1/resellers/bookings'), 0);

    await _tap(tester, _key('cart-charge-btn'));
    expect(find.text('Test Customer'), findsOneWidget);
  });

  testWidgets('a booking that fails can be tried again without a new charge', (tester) async {
    final app = await _pumpBoot(tester);
    app.backend.canCreateBooking = false;
    await _startQrPayment(tester);
    app.backend.paymentState = 'PAID';
    await tester.pump(const Duration(seconds: 3));
    await _settle(tester);
    expect(find.textContaining('Do not charge again'), findsOneWidget);
    expect(find.text('BK-TEST'), findsNothing);

    app.backend.canCreateBooking = true;
    await _tap(tester, _key('reseller-booking-retry'));
    expect(find.text('BK-TEST'), findsOneWidget);
    expect(app.backend.count('/v1/payments/authorize'), 1);
  });

  testWidgets('a paid sale without a booking gets one on the next start', (tester) async {
    final app = await _pumpBoot(tester);
    app.backend.canCreateBooking = false;
    await _startQrPayment(tester);
    app.backend.paymentState = 'PAID';
    await tester.pump(const Duration(seconds: 3));
    await _settle(tester);
    final failedAttempts = app.backend.count('/v1/resellers/bookings');

    app.backend.canCreateBooking = true;
    app.router.go(Routes.boot);
    await _settle(tester);
    expect(find.byType(OpenShiftScreen), findsOneWidget);
    expect(app.backend.count('/v1/resellers/bookings'), failedAttempts + 1);
    expect(app.backend.count('/v1/payments/authorize'), 1);
  });

  testWidgets('My Sales opens from the menu, and coming back keeps the cart', (tester) async {
    await _pumpBoot(tester);
    await _signIn(tester);
    await _tap(tester, find.text('Sunrise Walk').first);

    await _tap(tester, find.textContaining('Reseller T'));
    await _tap(tester, _key('session-action-reseller-sales'));
    expect(find.byType(ResellerSalesScreen), findsOneWidget);

    await _tap(tester, _key('reseller-sales-back-btn'));
    expect(find.byType(RegisterScreen), findsOneWidget);
    expect(find.byType(CartLineRow), findsOneWidget);
  });
}
