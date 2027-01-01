import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/core/ui/primitives/pos_primary_button.dart';
import 'package:pos/core/ui/primitives/pos_select_field.dart';
import 'package:pos/core/ui/store_money_scope.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_form_bloc.dart';
import 'package:pos/features/reseller/presentation/widgets/reseller_booking_form_modal.dart';

import '../unit/support/store_money_fixtures.dart';

final DateTime _now = DateTime(2030, 5, 20, 10, 5);

Finder _key(String value) => find.byKey(ValueKey<String>(value));

const Booking _booking = Booking(
  bookingCode: 'BK-TEST',
  guestName: 'Test Customer',
  totalAmountMinor: Money(150001, idr),
  paidAmountMinor: zeroIdr,
  remainingBalanceMinor: Money(150001, idr),
  status: BookingStatus.pendingPayment,
);

ResellerBookingFormBloc _bloc([
  ResellerBookingDraft draft = const ResellerBookingDraft(),
  UnpaidBookingCreator? create,
  bool canPayLater = true,
]) {
  final bloc = ResellerBookingFormBloc(
    clock: FakeDualClock(initialServerSyncedMs: _now.millisecondsSinceEpoch),
    initialDraft: draft,
    totalMinor: const Money(150001, idr),
    canPayLater: canPayLater,
    createUnpaidBooking: create ?? (_) async => const Ok<Booking>(_booking),
  );
  addTearDown(bloc.close);
  return bloc;
}

Future<void> _pumpForm(
  WidgetTester tester,
  ResellerBookingFormBloc bloc, {
  AppLanguage language = AppLanguage.english,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: PosTheme.light.copyWith(
        extensions: <ThemeExtension<dynamic>>[PosStrings.forLanguage(language)],
      ),
      builder: (_, child) => StoreMoneyScope(settings: idrStoreMoney, child: child!),
      home: Scaffold(
        body: BlocProvider<ResellerBookingFormBloc>.value(
          value: bloc,
          child: Builder(
            builder: (context) => Center(
              child: PosPrimaryButton(
                label: 'Open',
                onPressed: () => ResellerBookingFormModal.show(context, bloc),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

bool _canContinue(WidgetTester tester) =>
    tester.widget<PosPrimaryButton>(_key('reseller-booking-continue')).isEnabled;

Future<void> _pick<T>(WidgetTester tester, String key, T value) async {
  tester.widget<PosSelectField<T>>(_key(key)).onChanged!(value);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('payment cannot start without a name and a time', (tester) async {
    final bloc = _bloc();
    await _pumpForm(tester, bloc);
    expect(_canContinue(tester), isFalse);

    await tester.enterText(_key('reseller-booking-name'), 'Test Customer');
    await _pick(tester, 'reseller-booking-day', DateTime(2030, 5, 21));
    expect(_canContinue(tester), isFalse);
    await _pick(tester, 'reseller-booking-time', 9 * 60);
    expect(_canContinue(tester), isTrue);

    await tester.enterText(_key('reseller-booking-name'), '   ');
    await tester.pump();
    expect(_canContinue(tester), isFalse);

    await tester.enterText(_key('reseller-booking-name'), 'Test Customer');
    await tester.pump();
    await tester.tap(_key('reseller-booking-continue'));
    await tester.pumpAndSettle();
    expect(find.byType(ResellerBookingFormModal), findsNothing);
    expect(bloc.state.isConfirmed, isTrue);
    expect(bloc.state.draft.scheduledAt, DateTime(2030, 5, 21, 9));
  });

  testWidgets('a time in the past is refused with a clear message', (tester) async {
    await _pumpForm(tester, _bloc(ResellerBookingDraft(guestName: 'Test', day: _now)));

    await _pick(tester, 'reseller-booking-time', 10 * 60);
    expect(find.text('This time has already passed. Choose a later time.'), findsOneWidget);
    expect(_canContinue(tester), isFalse);

    await _pick(tester, 'reseller-booking-time', 10 * 60 + 15);
    expect(_key('reseller-booking-time-past'), findsNothing);
    expect(_canContinue(tester), isTrue);
  });

  testWidgets('the first day offered is today, and choosing from the lists works', (tester) async {
    final bloc = _bloc();
    await _pumpForm(tester, bloc);

    await tester.tap(_key('reseller-booking-day'));
    await tester.pumpAndSettle();
    expect(find.text('19 May 2030'), findsNothing);
    await tester.tap(find.text('20 May 2030'));
    await tester.pumpAndSettle();
    expect(bloc.state.draft.day, DateTime(2030, 5, 20));
  });

  testWidgets('closing the form keeps what was entered', (tester) async {
    final bloc = _bloc();
    await _pumpForm(tester, bloc);
    await tester.enterText(_key('reseller-booking-name'), 'Test Customer');
    await tester.enterText(_key('reseller-booking-note'), 'Window seat');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(bloc.state.isConfirmed, isFalse);

    await _pumpForm(tester, _bloc(bloc.state.draft));
    expect(find.text('Test Customer'), findsOneWidget);
    expect(find.text('Window seat'), findsOneWidget);
  });

  testWidgets('the note and the button stay visible above a phone keyboard', (tester) async {
    await _pumpForm(tester, _bloc());
    await tester.tap(_key('reseller-booking-note'));
    tester.view.viewInsets = const FakeViewPadding(bottom: 336);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    for (final key in <String>['reseller-booking-note', 'reseller-booking-continue']) {
      expect(tester.getRect(_key(key)).bottom, lessThanOrEqualTo(844 - 336));
    }
  });

  testWidgets('each payment choice shows what is paid now and at check-in', (tester) async {
    final bloc = _bloc();
    await _pumpForm(tester, bloc);
    Finder amount(String key, String text) =>
        find.descendant(of: _key(key), matching: find.textContaining(text, findRichText: true));

    expect(amount('reseller-pay-now', '150.001'), findsOneWidget);
    await tester.ensureVisible(_key('reseller-plan-half'));
    await tester.tap(_key('reseller-plan-half'));
    await tester.pumpAndSettle();
    expect(amount('reseller-pay-now', '75.001'), findsOneWidget);
    expect(amount('reseller-pay-at-check-in', '75.000'), findsOneWidget);
    expect(find.text('Continue to Payment'), findsOneWidget);

    await tester.tap(_key('reseller-plan-at_check_in'));
    await tester.pumpAndSettle();
    expect(amount('reseller-pay-at-check-in', '150.001'), findsOneWidget);
    expect(find.text('Create Booking'), findsOneWidget);
  });

  testWidgets('a booking without payment that fails stays open and can be tried again', (
    tester,
  ) async {
    var attempts = 0;
    final bloc = _bloc(
      ResellerBookingDraft(
        guestName: 'Test Customer',
        day: DateTime(2030, 5, 21),
        minuteOfDay: 540,
        paymentPlan: ResellerPaymentPlan.atCheckIn,
      ),
      (_) async {
        attempts += 1;
        return attempts == 1
            ? Err<Booking>(
                ResultError(code: NoticeCode.resellerBookingNotSaved.wireValue, message: 'offline'),
              )
            : const Ok<Booking>(_booking);
      },
    );
    await _pumpForm(tester, bloc);

    await tester.tap(_key('reseller-booking-continue'));
    await tester.pumpAndSettle();
    expect(_key('reseller-booking-not-saved'), findsOneWidget);
    expect(bloc.state.isConfirmed, isFalse);

    await tester.pump(const Duration(seconds: 2));
    await tester.tap(_key('reseller-booking-continue'));
    await tester.pumpAndSettle();
    expect(find.byType(ResellerBookingFormModal), findsNothing);
    expect(bloc.state.createdBooking, _booking);
  });

  testWidgets('an order with a coupon is paid in full now', (tester) async {
    final bloc = _bloc(
      const ResellerBookingDraft(paymentPlan: ResellerPaymentPlan.half),
      null,
      false,
    );
    await _pumpForm(tester, bloc);
    expect(_key('reseller-payment-plan'), findsNothing);
    expect(_key('reseller-plan-coupon-note'), findsOneWidget);
    expect(bloc.state.draft.paymentPlan, ResellerPaymentPlan.full);
  });

  testWidgets('the form is shown in Indonesian', (tester) async {
    await _pumpForm(tester, _bloc(), language: AppLanguage.indonesian);

    expect(find.text('Detail Booking'), findsOneWidget);
    expect(find.text('Nama pelanggan'), findsOneWidget);
    expect(find.text('Lanjut ke Pembayaran'), findsOneWidget);
    expect(find.text('Bayar Setengah'), findsOneWidget);
  });
}
