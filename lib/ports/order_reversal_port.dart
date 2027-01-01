import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/refund_record.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';

abstract interface class OrderReversalPort {
  Future<ShiftSession?> getShiftOfOrder(String orderId);
  Future<List<RefundRecord>> getRefundsForOrder(String orderId);
  Future<List<Order>> findSettledOrders(String query);
  Future<int> countCardRefundsSince({required String cardTokenHash, required int sinceServerMs});
  Future<Map<TenderType, Money>> getRefundTotalsSince(int sinceServerMs);
}
