import 'package:pos/domain/value_objects/result.dart';

abstract interface class BookingCheckInPort {
  Future<Result<Object>> confirmCheckIn({required String bookingCode, String? orderId});
}
