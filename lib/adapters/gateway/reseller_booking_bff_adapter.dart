import 'package:dio/dio.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/reseller_booking_dao.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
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
        '/v1/resellers/bookings',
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
      'guestName': request.guestName,
      'scheduledAtMs': request.scheduledAtMs,
      'scheduledTimeLabel': request.scheduledTimeLabel,
      'notes': request.note,
      'items': <Map<String, Object?>>[
        for (final item in items)
          <String, Object?>{
            'sku': item.sku,
            'name': item.name,
            'unitPriceMinor': item.unitPriceMinor.minor,
            'quantity': item.quantity,
          },
      ],
    };
  }

  static Err<T> _notCreated<T>() => Err<T>(
    ResultError(
      code: NoticeCode.resellerBookingNotCreated.wireValue,
      message: 'The booking is not created yet.',
      retryable: true,
    ),
  );
}
