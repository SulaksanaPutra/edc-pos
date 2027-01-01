import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/held_order_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:pos/adapters/gateway/reseller_booking_bff_adapter.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/enums/account_code.dart';
import 'package:pos/domain/enums/app_language.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/operator_role.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/reseller_payment_plan.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/financial/order_pricing_calculator.dart';
import 'package:pos/domain/ledger/single_payment_completer.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/payment_execution/application/saved_payment.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_booking_bloc.dart';
import 'package:pos/ports/payment_gateway_port.dart';
import 'package:pos/ports/reseller_booking_port.dart';

import 'support/store_money_fixtures.dart';
import 'support/stub_bff.dart';

const Money _price = Money(150000, idr);

const ResellerBookingRequest _request = ResellerBookingRequest(
  guestName: 'Test Customer',
  scheduledAtMs: 1900000000000,
  scheduledTimeLabel: '17 Mar 2030, 09:00',
  totalMinor: _price,
  paymentPlan: ResellerPaymentPlan.full,
  dueNowMinor: _price,
  note: 'Window seat',
);

const ResellerSession _session = ResellerSession(
  reseller: Operator(
    id: 'reseller-01',
    displayName: 'Test Reseller',
    shortName: 'Reseller',
    role: OperatorRole.reseller,
    pinHash: 'none',
  ),
  accessToken: 'token-1',
);

const Order _order = Order(
  id: 'RS-1',
  receiptNumber: '#RS-1',
  shiftId: null,
  resellerId: 'reseller-01',
  resellerBooking: _request,
  operatorId: 'reseller-01',
  subtotalMinor: _price,
  discountMode: DiscountMode.none,
  discountMinor: zeroIdr,
  netTaxableMinor: _price,
  tax: idrTax,
  taxMinor: zeroIdr,
  cashRoundingMinor: zeroIdr,
  mdrMinor: zeroIdr,
  totalMinor: _price,
  refundableRemainingMinor: _price,
  status: OrderStatus.locked,
  version: 1,
  createdAtServerMs: 1,
  updatedAtServerMs: 1,
);

const PaymentLeg _leg = PaymentLeg(
  id: 'leg-RS-1',
  orderId: 'RS-1',
  legIndex: 1,
  idempotencyKey: 'key-RS-1',
  tenderType: TenderType.qris,
  amountMinor: _price,
  fsmState: PaymentLegState.inFlight,
  fsmRank: 1,
  serverEventSeq: 0,
  gatewayIntentId: 'qris-1',
  createdAtServerMs: 1,
  updatedAtServerMs: 1,
);

const StubReply _created = (
  statusCode: 201,
  body: <String, Object?>{
    'bookingCode': 'BK-TEST',
    'guestName': 'Test Customer',
    'totalAmountMinor': 150000,
    'paidAmountMinor': 150000,
    'remainingBalanceMinor': 0,
    'status': 'paid',
    'scheduledTimeLabel': '17 Mar 2030, 09:00',
  },
);

final class _FailsOnce implements ResellerBookingPort {
  int attempts = 0;

  @override
  Future<Result<Booking>> createBooking(String orderId) async {
    attempts += 1;
    return attempts == 1
        ? const Err<Booking>(ResultError(code: 'RESELLER_BOOKING_NOT_CREATED', message: 'offline'))
        : Ok<Booking>(Booking.fromJson(_created.body, idr));
  }

  @override
  Future<Result<Booking>> createUnpaidBooking({
    required ResellerSession session,
    required String requestId,
    required ResellerBookingRequest request,
    required List<BookingLineItem> items,
  }) => throw UnimplementedError();

  @override
  Future<Result<int>> createMissingBookings() async => const Ok<int>(0);
}

void main() {
  late PosDatabase db;
  late WalDao wal;
  late StubBff bff;
  late HeldOrderDao orderItems;

  ResellerBookingBffAdapter adapter() => ResellerBookingBffAdapter(
    dio: bff.dio,
    database: db,
    walRepository: wal,
    orderItems: orderItems,
  );

  Future<void> pay() => SinglePaymentCompleter(wal).completePaidLeg(
    _leg.copyWith(fsmState: PaymentLegState.paid, fsmRank: PaymentLegState.paid.rank),
  );

  setUp(() async {
    db = PosDatabase(NativeDatabase.memory());
    wal = WalDao(db);
    orderItems = HeldOrderDao(db);
    bff = StubBff((_) => _created);
    await seedStore(db);
    await wal.insertOperatorIfAbsent(
      const Operator(
        id: 'reseller-01',
        displayName: 'Test Reseller',
        shortName: 'Reseller',
        role: OperatorRole.reseller,
        pinHash: 'none',
        isActive: false,
      ),
    );
    await wal.commitOrderAndLegs(
      order: _order,
      lineItems: const <OrderLineItem>[
        OrderLineItem(
          id: 'RS-1-line-1',
          orderId: 'RS-1',
          sku: 'TOUR-1',
          name: 'Sunrise Walk',
          unitPriceMinor: _price,
          quantity: 1,
          lineTotalMinor: _price,
        ),
      ],
      legs: const <PaymentLeg>[_leg],
    );
  });

  tearDown(() async {
    await orderItems.dispose();
    await db.close();
  });

  test('the booking is only created after the payment is confirmed', () async {
    expect((await wal.getOrderById('RS-1'))?.resellerBooking, _request);
    expect(await adapter().createBooking('RS-1'), isA<Err<Booking>>());
    expect(await adapter().createMissingBookings(), const Ok<int>(0));
    expect(bff.requests, isEmpty);

    await pay();
    final result = await adapter().createBooking('RS-1');
    expect((result as Ok<Booking>).value.bookingCode, 'BK-TEST');
    final request = bff.requests.single;
    expect(request.path, '/v1/resellers/bookings');
    expect(request.data, <String, Object?>{
      'resellerId': 'reseller-01',
      'orderId': 'RS-1',
      'gatewayIntentId': 'qris-1',
      'paymentPlan': 'full',
      'dueNowMinor': 150000,
      'totalAmountMinor': 150000,
      'guestName': 'Test Customer',
      'scheduledAtMs': 1900000000000,
      'scheduledTimeLabel': '17 Mar 2030, 09:00',
      'notes': 'Window seat',
      'items': <Map<String, Object?>>[
        <String, Object?>{
          'sku': 'TOUR-1',
          'name': 'Sunrise Walk',
          'unitPriceMinor': 150000,
          'quantity': 1,
        },
      ],
    });
  });

  test('a part payment is kept as a deposit until the visit', () async {
    const request = ResellerBookingRequest(
      guestName: 'Test Customer',
      scheduledAtMs: 1900000000000,
      scheduledTimeLabel: '17 Mar 2030, 09:00',
      totalMinor: Money(300000, idr),
      paymentPlan: ResellerPaymentPlan.partial,
      dueNowMinor: _price,
    );
    final order = Order.fromJson(<String, Object?>{
      ..._order.toJson(),
      'id': 'RS-2',
      'receiptNumber': '#RS-2',
      'taxMinor': 1000,
      'resellerBooking': request.toJson(),
    }, idr);
    final leg = _leg.copyWith(
      id: 'leg-RS-2',
      orderId: 'RS-2',
      idempotencyKey: 'key-RS-2',
      fsmState: PaymentLegState.paid,
      fsmRank: PaymentLegState.paid.rank,
    );
    await wal.commitOrderAndLegs(
      order: order,
      lineItems: const <OrderLineItem>[],
      legs: <PaymentLeg>[leg],
    );
    await SinglePaymentCompleter(wal).completePaidLeg(leg);
    expect(
      (await wal.getLedgerEntriesForOrder('RS-2')).map((entry) => entry.accountCode),
      <AccountCode>[AccountCode.merchantClearing, AccountCode.customerDeposits],
    );
  });

  for (final state in <PaymentLegState>[PaymentLegState.failed, PaymentLegState.expired]) {
    test('a ${state.name} payment creates no booking', () async {
      await SinglePaymentCompleter(
        wal,
      ).closeUnpaidLeg(_leg.copyWith(fsmState: state, fsmRank: state.rank));

      expect(await adapter().createMissingBookings(), const Ok<int>(0));
      expect(await adapter().createBooking('RS-1'), isA<Err<Booking>>());
      expect(bff.requests, isEmpty);
    });
  }

  test('a booking that failed is created on the next start, once, without a new charge', () async {
    await pay();
    bff.onRequest = (_) => null;
    expect(await adapter().createBooking('RS-1'), isA<Err<Booking>>());
    expect(await adapter().createMissingBookings(), const Ok<int>(0));

    bff.onRequest = (_) => _created;
    expect(await adapter().createMissingBookings(), const Ok<int>(1));
    expect(await adapter().createMissingBookings(), const Ok<int>(0));
    expect(bff.requests.map((request) => request.path).toSet(), <String>{'/v1/resellers/bookings'});
    expect(await wal.getLedgerEntriesForOrder('RS-1'), hasLength(2));
  });

  test('the payment request names the reseller, and a store sale does not', () async {
    Future<RequestOptions> authorize(String? resellerId) async {
      await CloudBffGatewayAdapter(dio: bff.dio, storeSettings: wal).authorize(
        GatewayPaymentRequest(
          orderId: 'RS-1',
          paymentLegId: 'leg-RS-1',
          idempotencyKey: 'key-RS-1',
          tenderType: TenderType.qris,
          amountMinor: _price,
          resellerId: resellerId,
        ),
      );
      return bff.requests.last;
    }

    expect(((await authorize('reseller-01')).data as Map)['resellerId'], 'reseller-01');
    expect((await authorize(null)).data as Map, isNot(contains('resellerId')));
  });

  test('a failed booking is tried again by itself until it works', () async {
    final port = _FailsOnce();
    final bloc = ResellerBookingBloc(
      bookingPort: port,
      orderId: 'RS-1',
      retryInterval: const Duration(milliseconds: 10),
    )..add(const ResellerBookingCreationRequested());
    addTearDown(bloc.close);

    await expectLater(
      bloc.stream,
      emitsInOrder(<Matcher>[
        isA<ResellerBookingState>().having((state) => state.isCreating, 'isCreating', isTrue),
        isA<ResellerBookingState>().having((state) => state.errorNotice, 'error', isNotNull),
        isA<ResellerBookingState>().having((state) => state.isCreating, 'isCreating', isTrue),
        isA<ResellerBookingState>().having(
          (state) => state.booking?.bookingCode,
          'code',
          'BK-TEST',
        ),
      ]),
    );
    expect(port.attempts, 2);
  });

  test('the booking details use the chosen language and need a name and a time', () {
    final draft = ResellerBookingDraft(
      guestName: ' Test Customer ',
      day: DateTime(2030, 5, 21),
      minuteOfDay: 9 * 60,
      note: ' ',
    );
    final request = draft.toRequest(AppLanguage.indonesian, totalMinor: _price);
    expect(request.guestName, 'Test Customer');
    expect(request.scheduledTimeLabel, startsWith('21 Mei 2030, 09:00'));
    expect(request.note, isNull);
    expect(
      () => const ResellerBookingDraft(
        guestName: 'A',
      ).toRequest(AppLanguage.english, totalMinor: _price),
      throwsStateError,
    );
  });

  test('a part payment starts at half, and both parts add up to the total', () {
    const total = Money(1255, idr);
    final draft = ResellerBookingDraft(
      guestName: 'Test',
      day: DateTime(2030, 5, 21),
      minuteOfDay: 540,
      paymentPlan: ResellerPaymentPlan.partial,
    );
    expect(draft.dueNow(total).minor, 628);

    final request = draft
        .copyWith(partAmountMinor: const Money(300, idr))
        .toRequest(AppLanguage.english, totalMinor: total);
    expect(request.dueNowMinor.minor, 300);
    expect(request.dueAtCheckInMinor.minor, 955);
    expect(ResellerBookingRequest.fromJson(request.toJson(), idr), request);

    for (final amount in const <Money>[zeroIdr, total, Money(1256, idr)]) {
      final invalid = draft.copyWith(partAmountMinor: amount);
      expect(invalid.isReadyAt(0, total: total), isFalse);
      expect(() => invalid.toRequest(AppLanguage.english, totalMinor: total), throwsStateError);
    }
  });

  test('a part payment charges the chosen amount but books the full total', () async {
    final config = (await wal.getTerminalConfig())!;
    final coordinator = AppRouteCoordinator()..startResellerSession(_session, config);
    addTearDown(coordinator.dispose);
    final pricing = OrderPricingCalculator.calculate(
      subtotalMinor: _price,
      discountMode: DiscountMode.none,
      hasCashTender: false,
      settings: config.moneySettings,
    );
    final cart = CartState(pricing: pricing);
    coordinator
      ..resellerBookingDraft = ResellerBookingDraft(
        guestName: 'Test Customer',
        day: DateTime(2030, 5, 21),
        minuteOfDay: 540,
        paymentPlan: ResellerPaymentPlan.partial,
        partAmountMinor: const Money(40000, idr),
      )
      ..setPendingCart(cart, TenderType.qris);

    final dueNow = coordinator.amountDueNowMinor(cart);
    final saved = await coordinator.buildPendingPayment(
      walRepository: wal,
      clock: FakeDualClock(),
      amountMinor: dueNow,
      tenderType: TenderType.qris,
      idempotencyKey: 'key-3',
    );
    expect(dueNow, 40000);
    expect(saved.leg.amountMinor.minor, dueNow);
    expect(saved.order.resellerBooking?.totalMinor, pricing.totalMinor);
    expect(saved.order.resellerBooking?.dueNowMinor.minor, 40000);
  });

  test('the receipt of a partly paid sale shows the total, what was paid and what is left', () {
    final lines = ReceiptPrintFormatter.formatItemizedReceiptLines(
      orderId: 'RS-1',
      totalMinor: const Money(75000, idr),
      railLabel: 'QRIS',
      strings: PosStrings.forLanguage(AppLanguage.english).receipt,
      printCountBeforeIncrement: 0,
      order: Order.fromJson(<String, Object?>{
        ..._order.toJson(),
        'resellerBooking': <String, Object?>{
          ..._request.toJson(),
          'paymentPlan': 'partial',
          'dueNowMinor': 75000,
        },
      }, idr),
    );
    expect(lines, contains('TOTAL | ${_price.format()}'));
    expect(lines, contains('Paid | ${const Money(75000, idr).format()}'));
    expect(lines, contains('Balance Due | ${const Money(75000, idr).format()}'));
  });

  test('pay at check-in is booked with the sign-in, and a failure is explained', () async {
    Future<Result<Booking>> create() => adapter().createUnpaidBooking(
      session: _session,
      requestId: 'req-1',
      request: _request,
      items: const <BookingLineItem>[
        BookingLineItem(sku: 'TOUR-1', name: 'Sunrise Walk', unitPriceMinor: _price, quantity: 2),
      ],
    );

    expect(await create(), isA<Ok<Booking>>());
    final sent = bff.requests.single;
    expect(sent.headers['Authorization'], 'Bearer token-1');
    expect(sent.data, containsPair('requestId', 'req-1'));
    expect(sent.data, containsPair('totalAmountMinor', 150000));

    bff.onRequest = (_) => null;
    expect(
      (await create() as Err<Booking>).error.code,
      NoticeCode.resellerBookingNotSaved.wireValue,
    );
    bff.onRequest = (_) => (statusCode: 401, body: <String, Object?>{});
    expect((await create() as Err<Booking>).error.code, NoticeCode.resellerSignInExpired.wireValue);
  });

  test('a reseller sale is saved with its booking and left out of shift sales', () async {
    final config = (await wal.getTerminalConfig())!;
    final coordinator = AppRouteCoordinator()..startResellerSession(_session, config);
    addTearDown(coordinator.dispose);
    final clock = FakeDualClock();
    Future<SavedPayment> build() => coordinator.buildPendingPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 150000,
      tenderType: TenderType.qris,
      idempotencyKey: 'key-2',
    );
    await expectLater(build(), throwsStateError);

    coordinator.resellerBookingDraft = ResellerBookingDraft(
      guestName: 'Test Customer',
      day: DateTime(2030, 5, 21),
      minuteOfDay: 9 * 60,
    );
    await coordinator.recordAndPersistPayment(
      walRepository: wal,
      clock: clock,
      amountMinor: 150000,
      tenderType: TenderType.qris,
    );

    final saved = await wal.getOrderById(coordinator.lastOrderId!);
    expect(saved?.shiftId, isNull);
    expect(saved?.resellerBooking?.guestName, 'Test Customer');
    expect(coordinator.totalSalesMinor, 0);
    expect(coordinator.recordedHistory, isEmpty);
    expect(coordinator.resellerBookingDraft, const ResellerBookingDraft());
  });
}
