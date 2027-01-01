import 'package:dio/dio.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/reseller_booking_dao.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/entities/reseller_booking_request.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/held_order_repository_port.dart';
import 'package:pos/ports/reseller_booking_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class ResellerBookingBffAdapter implements ResellerBookingPort {
  ResellerBookingBffAdapter({
    required Dio dio,
    required PosDatabase database,
    required WalRepositoryPort walRepository,
    required HeldOrderRepositoryPort orderItems,
  }) : _dio = dio,
       _bookings = ResellerBookingDao(database),
       _walRepository = walRepository,
       _orderItems = orderItems;

  static const String _path = '/v1/resellers/bookings';

  final Dio _dio;
  final ResellerBookingDao _bookings;
  final WalRepositoryPort _walRepository;
  final HeldOrderRepositoryPort _orderItems;

  @override
  Future<Result<Booking>> createBooking(String orderId) async {
    try {
      final order = await _walRepository.getOrderById(orderId);
      final legs = await _walRepository.getLegsForOrder(orderId);
      final paidLeg = legs.where(_isPaid).firstOrNull;
      if (order == null || paidLeg == null) {
        return _notCreated<Booking>();
      }
      final response = await _dio.post<Map<String, Object?>>(
        _path,
        data: _serialize(order, paidLeg, await _orderItems.getLineItemsForOrder(orderId)),
      );
      final booking = Booking.fromJson(
        response.data ?? const <String, Object?>{},
        order.totalMinor.currency,
      );
      await _bookings.saveBookingCode(orderId, booking.bookingCode);
      return Ok<Booking>(booking);
    } on Object {
      return _notCreated<Booking>();
    }
  }

  @override
  Future<Result<Booking>> createUnpaidBooking({
    required ResellerSession session,
    required String requestId,
    required ResellerBookingRequest request,
    required List<BookingLineItem> items,
  }) async {
    try {
      final response = await _dio.post<Map<String, Object?>>(
        _path,
        data: <String, Object?>{
          'requestId': requestId,
          ..._describe(request),
          'items': <Map<String, Object?>>[
            for (final item in items)
              _serializeItem(item.sku, item.name, item.unitPriceMinor, item.quantity),
          ],
        },
        options: Options(
          headers: <String, Object?>{'Authorization': 'Bearer ${session.accessToken}'},
        ),
      );
      return Ok<Booking>(
        Booking.fromJson(response.data ?? const <String, Object?>{}, request.totalMinor.currency),
      );
    } on DioException catch (error) {
      return _notSaved(
        error.response?.statusCode == 401
            ? NoticeCode.resellerSignInExpired
            : NoticeCode.resellerBookingNotSaved,
      );
    } on Object {
      return _notSaved(NoticeCode.resellerBookingNotSaved);
    }
  }

  @override
  Future<Result<int>> createMissingBookings() async {
    try {
      var createdCount = 0;
      for (final orderId in await _bookings.getPaidOrderIdsWithoutBooking()) {
        if (await createBooking(orderId) is Ok<Booking>) {
          createdCount += 1;
        }
      }
      return Ok<int>(createdCount);
    } on Object {
      return _notCreated<int>();
    }
  }

  static bool _isPaid(PaymentLeg leg) =>
      leg.fsmState == PaymentLegState.paid || leg.fsmState == PaymentLegState.settled;

  static Map<String, Object?> _serialize(
    Order order,
    PaymentLeg paidLeg,
    List<OrderLineItem> items,
  ) {
    final request = order.resellerBooking;
    if (request == null) {
      throw FormatException('Order ${order.id} has no booking details');
    }
    return <String, Object?>{
      'resellerId': order.resellerId,
      'orderId': order.id,
      'gatewayIntentId': paidLeg.gatewayIntentId,
      ..._describe(request),
      'items': <Map<String, Object?>>[
        for (final item in items)
          _serializeItem(item.sku, item.name, item.unitPriceMinor, item.quantity),
      ],
    };
  }

  static Map<String, Object?> _describe(ResellerBookingRequest request) => <String, Object?>{
    'paymentPlan': request.paymentPlan.wireValue,
    'dueNowMinor': request.dueNowMinor.minor,
    'totalAmountMinor': request.totalMinor.minor,
    'guestName': request.guestName,
    'scheduledAtMs': request.scheduledAtMs,
    'scheduledTimeLabel': request.scheduledTimeLabel,
    'notes': request.note,
  };

  static Map<String, Object?> _serializeItem(
    String sku,
    String name,
    Money unitPrice,
    int quantity,
  ) => <String, Object?>{
    'sku': sku,
    'name': name,
    'unitPriceMinor': unitPrice.minor,
    'quantity': quantity,
  };

  static Err<Booking> _notSaved(NoticeCode code) => Err<Booking>(
    ResultError(
      code: code.wireValue,
      message: 'The booking was not created.',
      retryable: code == NoticeCode.resellerBookingNotSaved,
    ),
  );

  static Err<T> _notCreated<T>() => Err<T>(
    ResultError(
      code: NoticeCode.resellerBookingNotCreated.wireValue,
      message: 'The booking is not created yet.',
      retryable: true,
    ),
  );
}
