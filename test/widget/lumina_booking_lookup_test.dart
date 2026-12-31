import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/gateway/booking_bff_adapter.dart';
import 'package:pos/core/capabilities/context/register_cart_gateway.dart';
import 'package:pos/core/capabilities/context/register_cart_snapshot.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/routing/payment_nav_guard.dart';
import 'package:pos/core/routing/router.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/theme/tokens.dart';
import 'package:pos/core/ui/app.dart';
import 'package:pos/core/utils/session_context.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/screens/register_screen.dart';
import 'package:pos/ports/booking_check_in_port.dart';
import 'package:pos/ports/master_data_sync_port.dart';
import 'package:pos/tenants/default/default_module.dart';
import 'package:pos/tenants/lumina/adapters/gateway/lumina_booking_bff_adapter.dart';
import 'package:pos/tenants/lumina/domain/entities/lumina_booking.dart';
import 'package:pos/tenants/lumina/features/register/presentation/widgets/lumina_booking_lookup_modal.dart';
import 'package:pos/tenants/lumina/lumina_module.dart';
import 'package:pos/tenants/lumina/lumina_profile.dart';
import 'package:pos/tenants/lumina/ports/lumina_booking_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _FakeLuminaBookingPort implements LuminaBookingPort {
  _FakeLuminaBookingPort(this.bookings);

  final List<LuminaBooking> bookings;
  final List<String> checkedInCodes = <String>[];

  @override
  Future<Result<List<LuminaBooking>>> listTodayBookings() async =>
      Ok<List<LuminaBooking>>(bookings);

  @override
  Future<Result<String>> confirmCheckIn({required String bookingCode, String? orderId}) async {
    checkedInCodes.add(bookingCode);
    return Ok<String>(bookingCode);
  }
}

final class _FakeCartGateway implements RegisterCartGateway {
  final List<Booking> appliedBookings = <Booking>[];

  @override
  RegisterCartSnapshot get current => const RegisterCartSnapshot(
    isEmpty: true,
    subtotalMinor: 0,
    discountMinor: 0,
    heldOrdersCount: 0,
  );

  @override
  Stream<RegisterCartSnapshot> get stream => const Stream<RegisterCartSnapshot>.empty();

  @override
  void addCatalogItem(CatalogItem item) {}

  @override
  void addCustomItem({required String name, required int unitPriceMinor}) {}

  @override
  void redeemCoupon(String code) {}

  @override
  void removeCoupon() {}

  @override
  void applyBookingCheckIn(Booking booking) => appliedBookings.add(booking);
}

LuminaBooking _booking({int priceMinor = 65000000, String statusLabel = 'Confirmed'}) =>
    LuminaBooking(
      code: 'APT-104',
      clientName: 'Maya Kartika',
      stylistName: 'Nadia',
      serviceName: 'Balayage Color',
      timeSlot: '10:30 AM',
      price: Money(priceMinor, idr),
      statusLabel: statusLabel,
    );

void main() {
  const cardKey = ValueKey<String>('salon-appt-APT-104');

  Future<({_FakeLuminaBookingPort port, _FakeCartGateway cart})> openAndTap(
    WidgetTester tester,
    LuminaBooking booking,
  ) async {
    tester.view.physicalSize = const Size(1180, 820);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final port = _FakeLuminaBookingPort(<LuminaBooking>[booking]);
    final cart = _FakeCartGateway();
    PosTokenResolver.activate(LuminaProfile.profile.tokens);
    addTearDown(() => PosTokenResolver.activate(PosTokenResolver.defaults));
    await tester.pumpWidget(
      MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.build(copy: LuminaProfile.profile.copy.english),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => LuminaBookingLookupModal.show(
                context: context,
                cartGateway: cart,
                bookingPort: port,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(cardKey));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return (port: port, cart: cart);
  }

  testWidgets('a paid appointment goes to the ticket without being checked in', (tester) async {
    final (:port, :cart) = await openAndTap(tester, _booking());

    expect(cart.appliedBookings.single.bookingCode, 'APT-104');
    expect(port.checkedInCodes, isEmpty);
    expect(find.byKey(cardKey), findsNothing);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  testWidgets('a free appointment is checked in directly with nothing to pay', (tester) async {
    final (:port, :cart) = await openAndTap(tester, _booking(priceMinor: 0));

    expect(port.checkedInCodes, <String>['APT-104']);
    expect(cart.appliedBookings, isEmpty);
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  for (final status in <String>['Checked In', 'Cancelled']) {
    testWidgets('a "$status" appointment cannot be selected again', (tester) async {
      final (:port, :cart) = await openAndTap(tester, _booking(statusLabel: status));

      expect(find.byKey(cardKey), findsOneWidget);
      expect(cart.appliedBookings, isEmpty);
      expect(port.checkedInCodes, isEmpty);
    });
  }

  for (final (mode, matcher) in <(AccessMode, Matcher)>[
    (AccessMode.selfCheckout, findsNothing),
    (AccessMode.cashierAdmin, findsOneWidget),
  ]) {
    testWidgets('appointment list button in ${mode.name} mode', (tester) async {
      tester.view.physicalSize = const Size(1180, 820);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final sl = GetIt.asNewInstance();
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await seedStore(db);
      await registerStagingDependencies(
        tenant: LuminaModule.instance,
        locator: sl,
        databaseOverride: db,
      );
      await tester.pumpWidget(
        PosApp(
          router: createPosRouter(
            navGuard: sl<PaymentNavGuard>(),
            environmentLabel: 'STAGING',
            chaosEnabled: false,
            initialLocation: Routes.register,
            initialAccessMode: mode,
            locator: sl,
          ),
          environmentLabel: 'STAGING',
          chaosEnabled: false,
          sessionContext: sl<SessionContext>(),
          masterDataSync: sl<MasterDataSyncPort>(),
          copy: LuminaProfile.profile.copy,
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(RegisterScreen), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('cap-header-lumina_booking_lookup')), matcher);
    });
  }

  test('each tenant confirms check-in through its own service', () async {
    Future<BookingCheckInPort> portFor({required bool isLumina}) async {
      final sl = GetIt.asNewInstance();
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      await seedStore(db);
      await registerStagingDependencies(
        tenant: isLumina ? LuminaModule.instance : DefaultModule.instance,
        locator: sl,
        databaseOverride: db,
      );
      return sl<BookingCheckInPort>();
    }

    expect(await portFor(isLumina: true), isA<LuminaBookingBffAdapter>());
    expect(await portFor(isLumina: false), isA<BookingBffAdapter>());
  });
}
