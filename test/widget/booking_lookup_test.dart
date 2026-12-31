import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/booking_bff_adapter.dart';
import 'package:pos/core/copy/strings/receipt_strings_en.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_check_in_session.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/register/presentation/bloc/booking_lookup_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/cart_event.dart';
import 'package:pos/features/register/presentation/widgets/booking_lookup_modal.dart';
import 'package:pos/features/register/presentation/widgets/cart_summary_footer.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';

import '../unit/support/store_money_fixtures.dart';

final class _MockHttpClientAdapter implements HttpClientAdapter {
  _MockHttpClientAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);

  @override
  void close({bool force = false}) {}
}

final class _StreamingHttpClientAdapter implements HttpClientAdapter {
  _StreamingHttpClientAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options, Future<void>? cancelFuture) _handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options, cancelFuture);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Map<String, Object?> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: const <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

final class _SlowLookupBookingPort extends _FakeBookingPort {
  final Completer<void> releaseLookup = Completer<void>();

  @override
  Future<Result<Booking>> lookupBooking({required String code}) async {
    await releaseLookup.future;
    return super.lookupBooking(code: code);
  }
}

base class _FakeBookingPort implements BookingPort {
  int _sessionCounter = 0;
  final StreamController<Booking> _claimController = StreamController<Booking>.broadcast();
  final Map<String, Booking> _bookings = <String, Booking>{
    'BK-7F4K-9M2P': const Booking(
      bookingCode: 'BK-7F4K-9M2P',
      guestName: 'Raka Pratama',
      totalAmountMinor: Money(3000000, idr),
      paidAmountMinor: Money(1500000, idr),
      remainingBalanceMinor: Money(1500000, idr),
      status: BookingStatus.depositPaid,
      scheduledTimeLabel: '21:00 WITA',
      notes: 'Deposit paid online',
    ),
    'BK-3R8N-5W6Q': const Booking(
      bookingCode: 'BK-3R8N-5W6Q',
      guestName: 'Nadia Putri',
      totalAmountMinor: Money(2000000, idr),
      paidAmountMinor: zeroIdr,
      remainingBalanceMinor: Money(2000000, idr),
      status: BookingStatus.pendingPayment,
      scheduledTimeLabel: '19:30 WITA',
    ),
    'BK-9D2V-4H7T': const Booking(
      bookingCode: 'BK-9D2V-4H7T',
      guestName: 'Kevin Wijaya',
      totalAmountMinor: zeroIdr,
      paidAmountMinor: zeroIdr,
      remainingBalanceMinor: zeroIdr,
      status: BookingStatus.paid,
      scheduledTimeLabel: '22:00 WITA',
    ),
    'BK-6X5L-8C3J': const Booking(
      bookingCode: 'BK-6X5L-8C3J',
      guestName: 'Sinta Dewi',
      totalAmountMinor: Money(2500000, idr),
      paidAmountMinor: Money(2500000, idr),
      remainingBalanceMinor: zeroIdr,
      status: BookingStatus.checkedIn,
      scheduledTimeLabel: '20:00 WITA',
    ),
  };

  void simulatePhoneClaim(Booking booking) {
    _claimController.add(booking);
  }

  @override
  Future<void> dispose() => _claimController.close();

  @override
  Future<BookingCheckInSession> createCheckInSession({required String terminalId}) async {
    _sessionCounter += 1;
    final suffix = _sessionCounter.toString().padLeft(4, '0');
    final sessionId = 'CHK-$suffix-ABCDEF';
    const issuedAt = 1735000000000;
    const expiresAt = issuedAt + 60000;
    const watermark = '0123456789ABCDEF';
    return BookingCheckInSession(
      sessionId: sessionId,
      terminalId: terminalId,
      qrPayload: 'CHECKIN:$sessionId:$terminalId:$issuedAt:NONCE:$watermark',
      issuedAtServerMs: issuedAt,
      expiresAtServerMs: expiresAt,
      watermark: watermark,
    );
  }

  @override
  Stream<Booking> watchCheckInSession({required String sessionId}) => _claimController.stream;

  @override
  Future<Result<Booking>> lookupBooking({required String code}) async {
    final normalized = BookingBffAdapter.normalizeCode(code);
    final booking = _bookings[normalized];
    if (booking == null) {
      return Err<Booking>(
        ResultError(
          code: NoticeCode.bookingNotFound.wireValue,
          message: 'Booking not found.',
          subject: normalized,
        ),
      );
    }
    return Ok<Booking>(booking);
  }

  @override
  Future<Result<Booking>> confirmCheckIn({required String bookingCode, String? orderId}) async {
    final normalized = BookingBffAdapter.normalizeCode(bookingCode);
    final existing = _bookings[normalized];
    if (existing == null) {
      return Err<Booking>(
        ResultError(
          code: NoticeCode.bookingNotFound.wireValue,
          message: 'Booking not found.',
          subject: normalized,
        ),
      );
    }
    if (existing.status == BookingStatus.checkedIn) {
      return Err<Booking>(
        ResultError(
          code: NoticeCode.checkInAlreadyDone.wireValue,
          message: 'This booking has already been checked in.',
        ),
      );
    }
    final updated = existing.copyWith(
      status: BookingStatus.checkedIn,
      paidAmountMinor: existing.totalAmountMinor,
      remainingBalanceMinor: zeroIdr,
    );
    _bookings[normalized] = updated;
    return Ok<Booking>(updated);
  }
}

class _InMemoryHeldOrderRepository implements HeldOrderRepositoryPort {
  @override
  Future<void> parkHeldOrder({
    required Order order,
    required List<OrderLineItem> lineItems,
  }) async {}

  @override
  Future<List<Order>> getHeldOrders(String shiftId) async => const <Order>[];

  @override
  Future<int> getHeldOrdersCount(String shiftId) async => 0;

  @override
  Stream<int> watchHeldOrdersCount(String shiftId) => Stream<int>.value(0);

  @override
  Future<List<OrderLineItem>> getLineItemsForOrder(String orderId) async => const <OrderLineItem>[];

  @override
  Future<HeldOrderSnapshot?> resumeHeldOrder({
    required String heldOrderId,
    required int nowServerMs,
    Order? parkCurrentOrder,
    List<OrderLineItem>? parkCurrentLineItems,
  }) async => null;

  @override
  Future<bool> discardHeldOrder({required String orderId, required int nowServerMs}) async => false;

  @override
  Future<void> dispose() async {}
}

void main() {
  group('BookingBffAdapter', () {
    test('normalizes plain codes, BOOKING: prefix, and booking URLs', () {
      expect(BookingBffAdapter.normalizeCode('  bk-7f4k-9m2p '), 'BK-7F4K-9M2P');
      expect(BookingBffAdapter.normalizeCode('BOOKING:bk-3r8n-5w6q'), 'BK-3R8N-5W6Q');
      expect(BookingBffAdapter.normalizeCode('https://venue.app/b/bk-9d2v-4h7t'), 'BK-9D2V-4H7T');
      expect(
        BookingBffAdapter.normalizeCode('https://venue.app/checkin?code=bk-7f4k-9m2p'),
        'BK-7F4K-9M2P',
      );
    });

    test('creates check-in sessions and resolves bookings via BFF', () async {
      var sessionCount = 0;
      var checkedIn = false;
      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _MockHttpClientAdapter((options) async {
          if (options.path == '/v1/bookings/sessions') {
            sessionCount += 1;
            final suffix = sessionCount.toString().padLeft(4, '0');
            final sessionId = 'CHK-$suffix-ABCDEF';
            const issuedAt = 1735000000000;
            final watermark = sessionCount == 1 ? '0123456789ABCDEF' : 'FEDCBA9876543210';
            return _jsonResponse(<String, Object?>{
              'sessionId': sessionId,
              'terminalId': 'POS-DOOR-01',
              'qrPayload': 'CHECKIN:$sessionId:POS-DOOR-01:$issuedAt:NONCE$sessionCount:$watermark',
              'issuedAtServerMs': issuedAt,
              'expiresAtServerMs': issuedAt + 60000,
              'watermark': watermark,
            });
          }
          if (options.path == '/v1/bookings/BK-7F4K-9M2P') {
            return _jsonResponse(<String, Object?>{
              'bookingCode': 'BK-7F4K-9M2P',
              'guestName': 'Raka Pratama',
              'totalAmountMinor': 3000000,
              'paidAmountMinor': 1500000,
              'remainingBalanceMinor': 1500000,
              'status': 'deposit_paid',
            });
          }
          if (options.path == '/v1/bookings/BK-9D2V-4H7T') {
            return _jsonResponse(<String, Object?>{
              'bookingCode': 'BK-9D2V-4H7T',
              'guestName': 'Kevin Wijaya',
              'totalAmountMinor': 0,
              'paidAmountMinor': 0,
              'remainingBalanceMinor': 0,
              'status': 'paid',
            });
          }
          if (options.path == '/v1/bookings/BK-9D2V-4H7T/check-in') {
            if (checkedIn) {
              return _jsonResponse(<String, Object?>{}, statusCode: 409);
            }
            checkedIn = true;
            return _jsonResponse(<String, Object?>{
              'bookingCode': 'BK-9D2V-4H7T',
              'guestName': 'Kevin Wijaya',
              'totalAmountMinor': 0,
              'paidAmountMinor': 0,
              'remainingBalanceMinor': 0,
              'status': 'checked_in',
            });
          }
          return _jsonResponse(<String, Object?>{}, statusCode: 404);
        });

      final bffAdapter = BookingBffAdapter(storeSettings: const FixedStoreSettings(), dio: dio);
      final session = await bffAdapter.createCheckInSession(terminalId: 'POS-DOOR-01');
      expect(session.sessionId, 'CHK-0001-ABCDEF');
      expect(session.terminalId, 'POS-DOOR-01');
      expect(session.issuedAtServerMs, greaterThan(0));
      expect(session.expiresAtServerMs, greaterThan(session.issuedAtServerMs));
      expect(session.watermark, '0123456789ABCDEF');

      final refreshed = await bffAdapter.createCheckInSession(terminalId: 'POS-DOOR-01');
      expect(refreshed.sessionId, 'CHK-0002-ABCDEF');
      expect(refreshed.qrPayload, isNot(session.qrPayload));
      expect(refreshed.watermark, isNot(session.watermark));

      final depositResult = await bffAdapter.lookupBooking(code: 'BK-7F4K-9M2P');
      expect(depositResult, isA<Ok<Booking>>());
      final vip = (depositResult as Ok<Booking>).value;
      expect(vip.remainingBalanceMinor, const Money(1500000, idr));
      expect(vip.hasBalanceDue, isTrue);

      final guestListResult = await bffAdapter.lookupBooking(code: 'BK-9D2V-4H7T');
      expect(guestListResult, isA<Ok<Booking>>());
      final gl = (guestListResult as Ok<Booking>).value;
      expect(gl.remainingBalanceMinor, zeroIdr);
      expect(gl.isReadyForFreeCheckIn, isTrue);

      final checkInResult = await bffAdapter.confirmCheckIn(bookingCode: 'BK-9D2V-4H7T');
      expect(checkInResult, isA<Ok<Booking>>());
      expect((checkInResult as Ok<Booking>).value.status, BookingStatus.checkedIn);

      final duplicateCheckIn = await bffAdapter.confirmCheckIn(bookingCode: 'BK-9D2V-4H7T');
      expect(duplicateCheckIn, isA<Err<Booking>>());

      final missingResult = await bffAdapter.lookupBooking(code: 'NOPE-999');
      expect(missingResult, isA<Err<Booking>>());
    });

    test('cancels idle SSE check-in stream immediately and aborts Dio request', () async {
      final sseController = StreamController<Uint8List>();
      addTearDown(sseController.close);
      final streamOpened = Completer<void>();
      final requestCancelled = Completer<void>();

      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _StreamingHttpClientAdapter((options, cancelFuture) async {
          if (cancelFuture != null) {
            unawaited(
              cancelFuture.whenComplete(() {
                if (!requestCancelled.isCompleted) {
                  requestCancelled.complete();
                }
              }),
            );
          }
          if (!streamOpened.isCompleted) {
            streamOpened.complete();
          }
          return ResponseBody(
            sseController.stream,
            200,
            headers: const <String, List<String>>{
              Headers.contentTypeHeader: <String>['text/event-stream'],
            },
          );
        });

      final adapter = BookingBffAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        sessionDio: dio,
      );
      final subscription = adapter.watchCheckInSession(sessionId: 'CHK-0001-ABCDEF').listen((_) {});

      await streamOpened.future.timeout(const Duration(seconds: 2));
      await subscription.cancel().timeout(const Duration(seconds: 2));
      await requestCancelled.future.timeout(const Duration(seconds: 2));
    });

    test('emits claimed booking from SSE check-in stream and closes', () async {
      final sseController = StreamController<Uint8List>();
      addTearDown(sseController.close);

      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _StreamingHttpClientAdapter((options, cancelFuture) async {
          return ResponseBody(
            sseController.stream,
            200,
            headers: const <String, List<String>>{
              Headers.contentTypeHeader: <String>['text/event-stream'],
            },
          );
        });

      final adapter = BookingBffAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        sessionDio: dio,
      );
      final events = <Booking>[];
      final done = Completer<void>();
      final subscription = adapter
          .watchCheckInSession(sessionId: 'CHK-0002-ABCDEF')
          .listen(events.add, onDone: done.complete);

      await Future<void>.delayed(Duration.zero);
      final payload = jsonEncode(<String, Object?>{
        'booking': <String, Object?>{
          'bookingCode': 'BK-7F4K-9M2P',
          'guestName': 'Raka Pratama',
          'totalAmountMinor': 3000000,
          'paidAmountMinor': 1500000,
          'remainingBalanceMinor': 1500000,
          'status': 'deposit_paid',
        },
      });
      sseController.add(Uint8List.fromList(utf8.encode('event: claimed\ndata: $payload\n\n')));

      await done.future.timeout(const Duration(seconds: 2));
      expect(events, hasLength(1));
      expect(events.first.bookingCode, 'BK-7F4K-9M2P');
      await subscription.cancel();
    });
  });

  group('CartBloc CartBookingApplied', () {
    test('populates cart items from booking.items without booking info in item list', () async {
      final clock = FakeDualClock(initialServerSyncedMs: 1700000000000, initialMonotonicMs: 1000);
      final cartBloc = CartBloc(
        settings: idrStoreMoney,
        heldOrderDao: _InMemoryHeldOrderRepository(),
        clock: clock,
        shiftId: 'shift-1',
        operatorId: 'op-1',
      );

      const booking = Booking(
        bookingCode: 'BK-7F4K-9M2P',
        guestName: 'Raka Pratama',
        totalAmountMinor: Money(3000000, idr),
        paidAmountMinor: Money(1500000, idr),
        remainingBalanceMinor: Money(1500000, idr),
        status: BookingStatus.depositPaid,
        items: <BookingLineItem>[
          BookingLineItem(
            sku: 'PKG-VIP-TBL',
            name: 'VIP Table Package',
            unitPriceMinor: Money(2500000, idr),
            quantity: 1,
          ),
          BookingLineItem(
            sku: 'PKG-WELCOME',
            name: 'Welcome Drink Set',
            unitPriceMinor: Money(250000, idr),
            quantity: 2,
          ),
        ],
        notes: 'Deposit paid online',
      );

      cartBloc.add(const CartBookingApplied(booking));
      await Future<void>.delayed(Duration.zero);

      expect(cartBloc.state.activeBooking, booking);
      expect(cartBloc.state.items, hasLength(2));
      expect(cartBloc.state.items.first.name, 'VIP Table Package');
      expect(cartBloc.state.items.last.name, 'Welcome Drink Set');
      expect(cartBloc.state.items.last.quantity, 2);
      expect(cartBloc.state.items.any((line) => line.name.contains('BK-7F4K-9M2P')), isFalse);
      expect(cartBloc.state.items.any((line) => line.name.contains('Raka Pratama')), isFalse);
      expect(cartBloc.state.subtotalMinor, 3000000);
      expect(cartBloc.state.taxMinor, 330000);
      expect(cartBloc.state.depositPaidMinor, 1500000);
      expect(cartBloc.state.totalMinor, 1830000);

      cartBloc.add(const CartCleared());
      await Future<void>.delayed(Duration.zero);

      expect(cartBloc.state.activeBooking, isNull);
      expect(cartBloc.state.depositPaidMinor, 0);
      expect(cartBloc.state.items, isEmpty);

      await cartBloc.close();
    });

    testWidgets('CartSummaryFooter shows guest name and booking code on Deposit Paid row', (
      tester,
    ) async {
      final clock = FakeDualClock(initialServerSyncedMs: 1700000000000, initialMonotonicMs: 1000);
      final cartBloc = CartBloc(
        settings: idrStoreMoney,
        heldOrderDao: _InMemoryHeldOrderRepository(),
        clock: clock,
        shiftId: 'shift-1',
        operatorId: 'op-1',
      );

      const booking = Booking(
        bookingCode: 'BK-7F4K-9M2P',
        guestName: 'Raka Pratama',
        totalAmountMinor: Money(3000000, idr),
        paidAmountMinor: Money(1500000, idr),
        remainingBalanceMinor: Money(1500000, idr),
        status: BookingStatus.depositPaid,
        notes: 'Deposit paid online',
      );

      cartBloc.add(const CartBookingApplied(booking));
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));

      await tester.pumpWidget(
        MaterialApp(
          builder: idrMoneyBuilder,
          theme: PosTheme.light,
          home: Scaffold(
            body: CartSummaryFooter(
              state: cartBloc.state,
              isCompact: false,
              onOpenCouponModal: () {},
              onRemoveCoupon: () {},
              onHoldOrder: () {},
              onSplitPayment: () {},
              onCharge: () {},
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byKey(const ValueKey<String>('cart-deposit-paid-row')), findsOneWidget);
      expect(find.text('Deposit Paid'), findsOneWidget);
      expect(find.text('Raka Pratama · BK-7F4K-9M2P'), findsOneWidget);
      expect(find.text('-Rp 1.500.000'), findsOneWidget);
      expect(find.text('Balance Due'), findsOneWidget);
      expect(find.text('Rp 1.830.000'), findsOneWidget);

      await tester.runAsync(cartBloc.close);
    });
  });

  group('BookingLookupModal (POS Displays One-Time QR)', () {
    Widget buildModal({
      required BookingPort port,
      required ValueChanged<Booking> onProceedToPayment,
      ValueChanged<Booking>? onCheckInCompleted,
    }) {
      return MaterialApp(
        builder: idrMoneyBuilder,
        theme: PosTheme.light,
        home: Scaffold(
          body: BlocProvider<BookingLookupBloc>(
            create: (_) =>
                BookingLookupBloc(bookingPort: port, terminalId: 'POS-TERM-01')
                  ..add(const BookingLookupSessionStarted()),
            child: Center(
              child: BookingLookupModal(
                onProceedToPayment: onProceedToPayment,
                onCheckInCompleted: onCheckInCompleted,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('displays one-time POS QR and auto-loads booking when guest phone claims it', (
      tester,
    ) async {
      final port = _FakeBookingPort();
      Booking? selectedBooking;

      await tester.pumpWidget(
        buildModal(port: port, onProceedToPayment: (booking) => selectedBooking = booking),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-pos-qr-card')), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('booking-session-qr-code')), findsOneWidget);
      expect(find.text('One-Time Check-In QR'), findsNothing);
      expect(find.text('CHK-0001'), findsNothing);

      final lookup = await port.lookupBooking(code: 'BK-7F4K-9M2P') as Ok<Booking>;
      port.simulatePhoneClaim(lookup.value);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-details-card')), findsOneWidget);
      expect(find.text('Booking Pass'), findsOneWidget);
      expect(find.text('Raka Pratama'), findsOneWidget);
      expect(find.text('Total'), findsOneWidget);
      expect(find.text('Table Total'), findsNothing);
      expect(find.text('Referred By'), findsNothing);
      expect(find.byKey(const ValueKey<String>('booking-proceed-payment-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('booking-proceed-payment-btn')));
      await tester.pumpAndSettle();

      expect(selectedBooking?.bookingCode, 'BK-7F4K-9M2P');
      expect(selectedBooking?.remainingBalanceMinor, const Money(1500000, idr));

      await port.dispose();
    });

    testWidgets('supports manual booking code fallback for zero-balance guest list check-in', (
      tester,
    ) async {
      final port = _FakeBookingPort();
      addTearDown(port.dispose);
      Booking? checkedInBooking;

      await tester.pumpWidget(
        buildModal(
          port: port,
          onProceedToPayment: (_) {},
          onCheckInCompleted: (booking) => checkedInBooking = booking,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('booking-code-input')),
        'BK-9D2V-4H7T',
      );
      await tester.tap(find.byKey(const ValueKey<String>('booking-find-btn')));
      await tester.pumpAndSettle();

      expect(find.text('Kevin Wijaya'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('booking-confirm-checkin-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('booking-confirm-checkin-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-checked-in-banner')), findsOneWidget);
      expect(checkedInBooking?.bookingCode, 'BK-9D2V-4H7T');
      expect(checkedInBooking?.status, BookingStatus.checkedIn);
    });

    testWidgets('shows warning banner when manual booking code is not found', (tester) async {
      final port = _FakeBookingPort();
      addTearDown(port.dispose);

      await tester.pumpWidget(buildModal(port: port, onProceedToPayment: (_) {}));
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey<String>('booking-code-input')), 'BAD-404');
      await tester.tap(find.byKey(const ValueKey<String>('booking-find-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-lookup-error-banner')), findsOneWidget);
      expect(find.text('Booking "BAD-404" was not found.'), findsOneWidget);
    });

    testWidgets('already checked-in pass shows info banner only and does not trigger check-in', (
      tester,
    ) async {
      final port = _FakeBookingPort();
      addTearDown(port.dispose);
      var checkInCompletedCalls = 0;
      var proceedToPaymentCalls = 0;

      await tester.pumpWidget(
        buildModal(
          port: port,
          onProceedToPayment: (_) => proceedToPaymentCalls += 1,
          onCheckInCompleted: (_) => checkInCompletedCalls += 1,
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey<String>('booking-code-input')),
        'BK-6X5L-8C3J',
      );
      await tester.tap(find.byKey(const ValueKey<String>('booking-find-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-inactive-banner')), findsOneWidget);
      expect(find.text('Already Checked In'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('booking-confirm-checkin-btn')), findsNothing);
      expect(find.byKey(const ValueKey<String>('booking-proceed-payment-btn')), findsNothing);
      expect(checkInCompletedCalls, 0);
      expect(proceedToPaymentCalls, 0);
    });
  });

  group('ReceiptPrintFormatter.formatBookingCheckInLines', () {
    test('formats check-in receipt lines for zero-balance booking pass', () {
      const booking = Booking(
        bookingCode: 'BK-9D2V-4H7T',
        guestName: 'Kevin Wijaya',
        totalAmountMinor: zeroIdr,
        paidAmountMinor: zeroIdr,
        remainingBalanceMinor: zeroIdr,
        status: BookingStatus.checkedIn,
        scheduledTimeLabel: '22:00 WITA',
        notes: 'Front desk check-in',
      );

      final lines = ReceiptPrintFormatter.formatBookingCheckInLines(
        strings: const ReceiptStringsEn(),
        booking: booking,
        printCountBeforeIncrement: 0,
        timestamp: DateTime(2026, 12, 29, 21, 55),
      );

      expect(lines, contains('Check-In #BK-9D2V-4H7T | 21:55'));
      expect(lines, contains('Guest | Kevin Wijaya'));
      expect(lines, contains('Scheduled | 22:00 WITA'));
      expect(lines, contains('Notes | Front desk check-in'));
      expect(lines, contains('STATUS: CHECKED IN'));
    });
  });

  group('BookingLookupBloc', () {
    test('creates one-time session, looks up code, and resets to a fresh session', () async {
      final port = _FakeBookingPort();
      final bloc = BookingLookupBloc(bookingPort: port, terminalId: 'POS-TERM-01');
      expect(bloc.state.phase, BookingLookupPhase.idle);

      bloc.add(const BookingLookupSessionStarted());
      await bloc.stream.firstWhere((s) => s.session != null && !s.isCreatingSession);
      final firstSession = bloc.state.session;
      expect(firstSession, isNotNull);
      expect(firstSession!.sessionId, startsWith('CHK-0001-'));

      bloc.add(const BookingLookupCodeSubmitted('BK-3R8N-5W6Q'));
      await bloc.stream.firstWhere((s) => s.phase == BookingLookupPhase.found);
      expect(bloc.state.phase, BookingLookupPhase.found);
      expect(bloc.state.booking?.bookingCode, 'BK-3R8N-5W6Q');

      bloc.add(const BookingLookupResetRequested());
      await bloc.stream.firstWhere(
        (s) => s.phase == BookingLookupPhase.idle && s.session != null && !s.isCreatingSession,
      );
      expect(bloc.state.phase, BookingLookupPhase.idle);
      expect(bloc.state.booking, isNull);
      final secondSession = bloc.state.session;
      expect(secondSession, isNotNull);
      expect(secondSession!.sessionId, startsWith('CHK-0002-'));
      expect(secondSession.qrPayload, isNot(firstSession.qrPayload));

      await bloc.close();
      await port.dispose();
    });

    test('auto-rotates QR session on refreshInterval and clears session after check-in', () async {
      final port = _FakeBookingPort();
      final bloc = BookingLookupBloc(
        bookingPort: port,
        terminalId: 'POS-TERM-01',
        refreshInterval: const Duration(milliseconds: 30),
      )..add(const BookingLookupSessionStarted());
      await bloc.stream.firstWhere((s) => s.session != null && !s.isCreatingSession);
      final initialPayload = bloc.state.session?.qrPayload;
      expect(initialPayload, isNotNull);

      await Future<void>.delayed(const Duration(milliseconds: 60));
      final rotatedPayload = bloc.state.session?.qrPayload;
      expect(rotatedPayload, isNotNull);
      expect(rotatedPayload, isNot(initialPayload));

      bloc.add(const BookingLookupCodeSubmitted('BK-9D2V-4H7T'));
      await bloc.stream.firstWhere((s) => s.phase == BookingLookupPhase.found);
      bloc.add(const BookingLookupFreeCheckInConfirmed());
      await bloc.stream.firstWhere((s) => s.phase == BookingLookupPhase.checkedIn);
      expect(bloc.state.phase, BookingLookupPhase.checkedIn);
      expect(bloc.state.session, isNull);

      await bloc.close();
      await port.dispose();
    });

    test('keeps the found booking when QR rotation fires during a slow lookup', () async {
      final port = _SlowLookupBookingPort();
      final bloc = BookingLookupBloc(
        bookingPort: port,
        terminalId: 'POS-TERM-01',
        refreshInterval: const Duration(milliseconds: 20),
      )..add(const BookingLookupSessionStarted());
      addTearDown(() async {
        await bloc.close();
        await port.dispose();
      });
      await bloc.stream.firstWhere((s) => s.session != null && !s.isCreatingSession);

      bloc.add(const BookingLookupCodeSubmitted('BK-9D2V-4H7T'));
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(bloc.state.phase, BookingLookupPhase.loading);

      port.releaseLookup.complete();
      await bloc.stream.firstWhere((s) => s.phase == BookingLookupPhase.found);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(bloc.state.phase, BookingLookupPhase.found);
      expect(bloc.state.booking?.bookingCode, 'BK-9D2V-4H7T');
    });

    test('refreshes QR session promptly while previous BFF SSE stream is open and idle', () async {
      var sessionSeq = 0;
      final sseControllers = <StreamController<Uint8List>>[];
      addTearDown(() async {
        for (final controller in sseControllers) {
          await controller.close();
        }
      });
      final firstStreamCancelled = Completer<void>();
      final firstStreamOpened = Completer<void>();

      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _StreamingHttpClientAdapter((options, cancelFuture) async {
          if (options.method == 'POST' && options.path == '/v1/bookings/sessions') {
            sessionSeq += 1;
            final nowMs = DateTime.now().millisecondsSinceEpoch;
            final sessionId = 'CHK-000$sessionSeq-ABCDEF';
            return _jsonResponse(<String, Object?>{
              'sessionId': sessionId,
              'terminalId': 'POS-TERM-01',
              'qrPayload': 'CHECKIN:$sessionId:POS-TERM-01:$nowMs:NONCE$sessionSeq:WM$sessionSeq',
              'issuedAtServerMs': nowMs,
              'expiresAtServerMs': nowMs + 60000,
              'watermark': 'WM$sessionSeq',
            }, statusCode: 201);
          }
          if (options.method == 'GET' && options.path.endsWith('/stream')) {
            final controller = StreamController<Uint8List>();
            sseControllers.add(controller);
            final isFirst = sseControllers.length == 1;
            if (isFirst) {
              if (cancelFuture != null) {
                unawaited(
                  cancelFuture.whenComplete(() {
                    if (!firstStreamCancelled.isCompleted) {
                      firstStreamCancelled.complete();
                    }
                  }),
                );
              }
              if (!firstStreamOpened.isCompleted) {
                firstStreamOpened.complete();
              }
            }
            return ResponseBody(
              controller.stream,
              200,
              headers: const <String, List<String>>{
                Headers.contentTypeHeader: <String>['text/event-stream'],
              },
            );
          }
          return _jsonResponse(<String, Object?>{}, statusCode: 404);
        });

      final adapter = BookingBffAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        sessionDio: dio,
      );
      final bloc = BookingLookupBloc(
        bookingPort: adapter,
        terminalId: 'POS-TERM-01',
        refreshInterval: const Duration(minutes: 5),
      )..add(const BookingLookupSessionStarted());
      await firstStreamOpened.future.timeout(const Duration(seconds: 2));
      final firstSession = bloc.state.session;
      expect(firstSession?.sessionId, 'CHK-0001-ABCDEF');

      bloc.add(const BookingLookupSessionStarted());
      await firstStreamCancelled.future.timeout(const Duration(seconds: 2));
      if (bloc.state.session?.sessionId != 'CHK-0002-ABCDEF') {
        await bloc.stream
            .firstWhere((s) => s.session?.sessionId == 'CHK-0002-ABCDEF')
            .timeout(const Duration(seconds: 2));
      }
      final refreshedSession = bloc.state.session;
      expect(refreshedSession?.sessionId, 'CHK-0002-ABCDEF');
      expect(refreshedSession?.qrPayload, isNot(firstSession?.qrPayload));

      await bloc.close().timeout(const Duration(seconds: 2));
    });
  });
}
