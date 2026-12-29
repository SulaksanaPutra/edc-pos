import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/booking_bff_adapter.dart';
import 'package:pos/core/theme/theme.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/venue_booking.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/features/pos_register/presentation/bloc/booking_lookup_cubit.dart';
import 'package:pos/features/pos_register/presentation/bloc/booking_lookup_state.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/pos_register/presentation/bloc/cart_event.dart';
import 'package:pos/features/pos_register/presentation/widgets/booking_lookup_modal.dart';
import 'package:pos/ports/booking_port.dart';
import 'package:pos/ports/held_order_repository_port.dart';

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
}

void main() {
  group('BookingBffAdapter', () {
    test('normalizes plain codes, BOOKING: prefix, and booking URLs', () {
      expect(BookingBffAdapter.normalizeCode('  vip-101 '), 'VIP-101');
      expect(BookingBffAdapter.normalizeCode('BOOKING:tbl-202'), 'TBL-202');
      expect(BookingBffAdapter.normalizeCode('https://venue.app/b/gl-888'), 'GL-888');
      expect(BookingBffAdapter.normalizeCode('https://venue.app/checkin?code=vip-101'), 'VIP-101');
    });

    test('resolves offline demo bookings and confirms check-in', () async {
      final adapter = BookingBffAdapter();

      final depositResult = await adapter.lookupBooking(code: 'VIP-101');
      expect(depositResult, isA<BookingLookupSuccess>());
      final vip = (depositResult as BookingLookupSuccess).booking;
      expect(vip.remainingBalanceMinor, 1500000);
      expect(vip.hasBalanceDue, isTrue);

      final guestListResult = await adapter.lookupBooking(code: 'GL-888');
      expect(guestListResult, isA<BookingLookupSuccess>());
      final gl = (guestListResult as BookingLookupSuccess).booking;
      expect(gl.remainingBalanceMinor, 0);
      expect(gl.isReadyForFreeCheckIn, isTrue);

      final checkInResult = await adapter.confirmCheckIn(bookingCode: 'GL-888');
      expect(checkInResult, isA<BookingCheckInSuccess>());
      expect((checkInResult as BookingCheckInSuccess).booking.status, BookingStatus.checkedIn);

      final duplicateCheckIn = await adapter.confirmCheckIn(bookingCode: 'GL-888');
      expect(duplicateCheckIn, isA<BookingCheckInFailure>());

      final missingResult = await adapter.lookupBooking(code: 'NOPE-999');
      expect(missingResult, isA<BookingLookupFailure>());
    });
  });

  group('CartBloc CartBookingApplied', () {
    test('loads booking remaining balance into cart and clears on CartCleared', () async {
      final clock = FakeDualClock(initialServerSyncedMs: 1700000000000, initialMonotonicMs: 1000);
      final cartBloc = CartBloc(
        heldOrderDao: _InMemoryHeldOrderRepository(),
        clock: clock,
        shiftId: 'shift-1',
        operatorId: 'op-1',
      );

      const booking = VenueBooking(
        bookingCode: 'VIP-101',
        guestName: 'Raka Pratama',
        tableLabel: 'VIP Sofa 01',
        partySize: 6,
        totalAmountMinor: 3000000,
        paidAmountMinor: 1500000,
        remainingBalanceMinor: 1500000,
        status: BookingStatus.depositPaid,
      );

      cartBloc.add(const CartBookingApplied(booking));
      await Future<void>.delayed(Duration.zero);

      expect(cartBloc.state.activeBooking, booking);
      expect(cartBloc.state.items, hasLength(1));
      expect(cartBloc.state.items.first.sku, 'VIP-101');
      expect(cartBloc.state.items.first.unitPriceMinor, 1500000);
      expect(cartBloc.state.subtotalMinor, 1500000);

      cartBloc.add(const CartCleared());
      await Future<void>.delayed(Duration.zero);

      expect(cartBloc.state.activeBooking, isNull);
      expect(cartBloc.state.items, isEmpty);

      await cartBloc.close();
    });
  });

  group('BookingLookupModal', () {
    Widget buildModal({
      required BookingPort port,
      required ValueChanged<VenueBooking> onProceedToPayment,
      ValueChanged<VenueBooking>? onCheckInCompleted,
      Stream<String>? simulatedScanStream,
    }) {
      return MaterialApp(
        theme: PosTheme.light,
        home: Scaffold(
          body: BlocProvider<BookingLookupCubit>(
            create: (_) => BookingLookupCubit(bookingPort: port),
            child: Center(
              child: BookingLookupModal(
                useMockViewfinder: true,
                simulatedScanStream: simulatedScanStream,
                onProceedToPayment: onProceedToPayment,
                onCheckInCompleted: onCheckInCompleted,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('finds deposit-paid booking and triggers proceed to payment', (tester) async {
      final port = BookingBffAdapter();
      VenueBooking? selectedBooking;

      await tester.pumpWidget(
        buildModal(port: port, onProceedToPayment: (booking) => selectedBooking = booking),
      );

      await tester.enterText(find.byKey(const ValueKey<String>('booking-code-input')), 'VIP-101');
      await tester.tap(find.byKey(const ValueKey<String>('booking-find-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-details-card')), findsOneWidget);
      expect(find.text('Raka Pratama'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('booking-proceed-payment-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('booking-proceed-payment-btn')));
      await tester.pumpAndSettle();

      expect(selectedBooking?.bookingCode, 'VIP-101');
      expect(selectedBooking?.remainingBalanceMinor, 1500000);
    });

    testWidgets('checks in zero-balance guest list pass via simulated QR scan', (tester) async {
      final port = BookingBffAdapter();
      final scanController = StreamController<String>();
      VenueBooking? checkedInBooking;

      await tester.pumpWidget(
        buildModal(
          port: port,
          simulatedScanStream: scanController.stream,
          onProceedToPayment: (_) {},
          onCheckInCompleted: (booking) => checkedInBooking = booking,
        ),
      );

      scanController.add('BOOKING:GL-888');
      await tester.pumpAndSettle();

      expect(find.text('Kevin Wijaya'), findsOneWidget);
      expect(find.byKey(const ValueKey<String>('booking-confirm-checkin-btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey<String>('booking-confirm-checkin-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-checked-in-banner')), findsOneWidget);
      expect(checkedInBooking?.bookingCode, 'GL-888');
      expect(checkedInBooking?.status, BookingStatus.checkedIn);

      await scanController.close();
    });

    testWidgets('shows warning banner when booking code is not found', (tester) async {
      final port = BookingBffAdapter();

      await tester.pumpWidget(buildModal(port: port, onProceedToPayment: (_) {}));

      await tester.enterText(find.byKey(const ValueKey<String>('booking-code-input')), 'BAD-404');
      await tester.tap(find.byKey(const ValueKey<String>('booking-find-btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey<String>('booking-lookup-error-banner')), findsOneWidget);
      expect(find.text('Booking "BAD-404" was not found.'), findsOneWidget);
    });
  });

  group('BookingLookupCubit', () {
    test('transitions cleanly through lookup and reset', () async {
      final cubit = BookingLookupCubit(bookingPort: BookingBffAdapter());
      expect(cubit.state.phase, BookingLookupPhase.idle);

      await cubit.lookupCode('TBL-202');
      expect(cubit.state.phase, BookingLookupPhase.found);
      expect(cubit.state.booking?.bookingCode, 'TBL-202');

      cubit.reset();
      expect(cubit.state.phase, BookingLookupPhase.idle);
      expect(cubit.state.booking, isNull);

      await cubit.close();
    });
  });
}
