import 'package:get_it/get_it.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/booking_line_item.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/features/register/presentation/bloc/cart_state.dart';
import 'package:pos/features/reseller/application/reseller_booking_draft.dart';
import 'package:pos/ports/reseller_booking_port.dart';

Future<void> createMissingResellerBookings(GetIt locator) async {
  if (locator.isRegistered<ResellerBookingPort>()) {
    await locator<ResellerBookingPort>().createMissingBookings();
  }
}

Future<Result<Booking>> createUnpaidResellerBooking(
  GetIt locator,
  AppRouteCoordinator coordinator,
  ResellerBookingDraft draft,
  CartState cart,
) async {
  final session = coordinator.resellerSession;
  if (session == null) {
    return Err<Booking>(
      ResultError(
        code: NoticeCode.resellerSignInExpired.wireValue,
        message: NoticeCode.resellerSignInExpired.wireValue,
      ),
    );
  }
  final total = cart.pricing.totalMinor;
  return locator<ResellerBookingPort>().createUnpaidBooking(
    session: session,
    requestId: coordinator.unpaidBookingRequestId,
    request: draft.toRequest(coordinator.language, totalMinor: total),
    items: <BookingLineItem>[
      for (final item in cart.items)
        BookingLineItem(
          sku: item.sku,
          name: item.name,
          unitPriceMinor: Money(item.unitPriceMinor, total.currency),
          quantity: item.quantity,
        ),
    ],
  );
}
