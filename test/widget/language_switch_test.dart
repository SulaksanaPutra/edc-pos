import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/routing/hosts/receipt_route_host.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/utils/language_session.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/self_checkout_session.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/cart_panel.dart';
import 'package:pos/ports/language_preference_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/default/default_module.dart';

import '../unit/support/store_money_fixtures.dart';

class _FakePreferences implements LanguagePreferencePort {
  _FakePreferences({this.saved = AppLanguage.english, this.canSave = true});

  AppLanguage saved;
  final bool canSave;

  @override
  Future<Result<AppLanguage>> readLanguage() async => Ok<AppLanguage>(saved);

  @override
  Future<Result<AppLanguage>> saveLanguage(AppLanguage language) async {
    if (!canSave) {
      return const Err<AppLanguage>(ResultError(message: 'full'));
    }
    saved = language;
    return Ok<AppLanguage>(language);
  }
}

final Finder _languageButton = find.byKey(const ValueKey<String>('change-language-button'));
final Finder _indonesianOption = find.byKey(const ValueKey<String>('language-option-id'));

Future<GetIt> _dependencies(_FakePreferences preferences) async {
  final sl = GetIt.asNewInstance();
  final db = PosDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  await seedStore(db);
  await registerStagingDependencies(
    tenant: DefaultModule.instance,
    locator: sl,
    databaseOverride: db,
    languagePreferenceOverride: preferences,
  );
  await sl<LanguageSession>().load();
  return sl;
}

Future<void> _pumpApp(WidgetTester tester, GetIt sl, GoRouter router, {Size? size}) async {
  tester.view.physicalSize = size ?? const Size(1180, 820);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    PosApp(
      router: router,
      environmentLabel: 'STAGING',
      chaosEnabled: false,
      sessionContext: sl<SessionContext>(),
      masterDataSync: sl<MasterDataSyncPort>(),
      languageSession: sl<LanguageSession>(),
    ),
  );
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

GoRouter _router(GetIt sl, {String location = Routes.register, bool isGuest = false}) =>
    createPosRouter(
      navGuard: sl<PaymentNavGuard>(),
      environmentLabel: 'STAGING',
      chaosEnabled: false,
      initialLocation: location,
      initialAccessMode: isGuest ? AccessMode.selfCheckout : AccessMode.cashierAdmin,
      locator: sl,
    );

Future<void> _pickIndonesian(WidgetTester tester) async {
  await tester.tap(_languageButton);
  await tester.pumpAndSettle();
  expect(find.text('English'), findsOneWidget);
  expect(find.text('Bahasa Indonesia'), findsOneWidget);
  await tester.tap(_indonesianOption);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('staff switch the terminal and the choice is saved', (tester) async {
    final preferences = _FakePreferences();
    final sl = await _dependencies(preferences);
    await _pumpApp(tester, sl, _router(sl));
    expect(find.text('Current Order'), findsOneWidget);

    await _pickIndonesian(tester);

    expect(find.text('Current Order'), findsNothing);
    expect(preferences.saved, AppLanguage.indonesian);
  });

  testWidgets('staff are told when the choice could not be saved', (tester) async {
    final sl = await _dependencies(_FakePreferences(canSave: false));
    await _pumpApp(tester, sl, _router(sl));
    await tester.tap(_languageButton);
    await tester.pumpAndSettle();
    await tester.tap(_indonesianOption);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('belum tersimpan'), findsOneWidget);
    expect(sl<LanguageSession>().language, AppLanguage.indonesian);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('an open window changes language straight away', (tester) async {
    final sl = await _dependencies(_FakePreferences());
    await _pumpApp(tester, sl, _router(sl));
    await tester.tap(_languageButton);
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsOneWidget);

    await sl<LanguageSession>().selectForTerminal(AppLanguage.indonesian);
    await tester.pumpAndSettle();
    expect(find.text('Language'), findsNothing);
    expect(find.text('Bahasa'), findsOneWidget);
  });

  testWidgets('a guest choice is not saved and Start Over ends it', (tester) async {
    final preferences = _FakePreferences();
    final sl = await _dependencies(preferences);
    await _pumpApp(tester, sl, _router(sl, isGuest: true));
    await _pickIndonesian(tester);
    expect(sl<LanguageSession>().language, AppLanguage.indonesian);
    expect(preferences.saved, AppLanguage.english);

    tester
        .element(find.byType(CartPanel))
        .read<CartBloc>()
        .add(const CartCustomItemAdded(unitPriceMinor: 25000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('cart-clear-btn')));
    await tester.pumpAndSettle();

    expect(sl<LanguageSession>().language, AppLanguage.english);
    expect(find.text('Your Basket'), findsOneWidget);
  });

  for (final hasSession in <bool>[true, false]) {
    testWidgets('a new sale ends the guest language, session: $hasSession', (tester) async {
      final sl = await _dependencies(_FakePreferences());
      final session = sl<LanguageSession>();
      final coordinator = AppRouteCoordinator(
        initialAccessMode: AccessMode.selfCheckout,
        sessionContext: sl<SessionContext>(),
        languageSession: session,
      )..lastPaidAmountMinor = 25000;
      if (hasSession) {
        coordinator.activeSelfCheckoutSession = const SelfCheckoutSession(
          sessionId: 'S-1',
          terminalId: 'T-1',
          status: SelfCheckoutSessionStatus.active,
          createdAtServerMs: 1000,
          expiresAtMonotonicMs: 999999,
        );
      }
      await coordinator.selectLanguage(AppLanguage.indonesian);
      final router = GoRouter(
        initialLocation: Routes.receipt,
        routes: <RouteBase>[
          GoRoute(
            path: Routes.receipt,
            builder: (_, _) => ReceiptRouteHost(locator: sl, coordinator: coordinator),
          ),
          GoRoute(path: Routes.register, builder: (_, _) => const Text('REGISTER')),
        ],
      );
      await _pumpApp(tester, sl, router);
      expect(session.language, AppLanguage.indonesian);

      await tester.tap(find.byKey(const ValueKey<String>('receipt-start-new-sale-btn')));
      await tester.pumpAndSettle();
      expect(find.text('REGISTER'), findsOneWidget);
      expect(session.language, AppLanguage.english);
    });
  }

  test('ending the session or leaving self-checkout ends the guest language', () async {
    final session = LanguageSession();
    final coordinator = AppRouteCoordinator(
      initialAccessMode: AccessMode.selfCheckout,
      languageSession: session,
    );
    await coordinator.selectLanguage(AppLanguage.indonesian);
    coordinator.clearSession();
    expect(session.language, AppLanguage.english);

    coordinator.accessMode = AccessMode.selfCheckout;
    await coordinator.selectLanguage(AppLanguage.indonesian);
    coordinator.accessMode = AccessMode.cashierAdmin;
    expect(session.language, AppLanguage.english);
  });

  for (final size in const <Size>[Size(1180, 820), Size(390, 844)]) {
    for (final (name, location, isGuest) in const <(String, String, bool)>[
      ('open shift', Routes.boot, false),
      ('register', Routes.register, false),
      ('self-checkout', Routes.register, true),
      ('receipt', Routes.receipt, false),
    ]) {
      testWidgets('Indonesian $name fits ${size.width.toInt()}px', (tester) async {
        final sl = await _dependencies(_FakePreferences(saved: AppLanguage.indonesian));
        await _pumpApp(
          tester,
          sl,
          _router(sl, location: location, isGuest: isGuest),
          size: size,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }
}
