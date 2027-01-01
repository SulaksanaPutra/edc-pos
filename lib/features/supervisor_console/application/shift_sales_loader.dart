import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_method_kind.dart';
import 'package:pos/features/supervisor_console/application/shift_sales.dart';
import 'package:pos/features/supervisor_console/application/transaction_history_entry.dart';
import 'package:pos/features/supervisor_console/application/transaction_status.dart';
import 'package:pos/ports/wal_repository_port.dart';

final class ShiftSalesLoader {
  const ShiftSalesLoader(this._walRepository);

  final WalRepositoryPort _walRepository;

  Future<ShiftSales> load(String shiftId) async {
    final orders = await _walRepository.getCompletedOrders(shiftId);
    final history = await toHistory(orders);
    return ShiftSales(
      totalMinor: history
          .where((entry) => entry.status != TransactionStatus.voided)
          .fold<int>(0, (sum, entry) => sum + entry.amountMinor),
      history: history,
    );
  }

  Future<List<TransactionHistoryEntry>> toHistory(List<Order> orders) async =>
      <TransactionHistoryEntry>[
        for (final order in orders) _toEntry(order, await _walRepository.getLegsForOrder(order.id)),
      ];

  TransactionHistoryEntry _toEntry(Order order, List<PaymentLeg> legs) {
    return TransactionHistoryEntry(
      orderId: order.id,
      rrn: legs.map((leg) => leg.edcReference ?? leg.gatewayIntentId).nonNulls.firstOrNull ?? '-',
      authCode: legs.map((leg) => leg.approvalCode).nonNulls.firstOrNull ?? '-',
      maskedPan: legs.map((leg) => leg.maskedPan).nonNulls.firstOrNull ?? '-',
      paymentMethod: switch (legs) {
        [] => PaymentMethodKind.nothingDue,
        [final leg] => PaymentMethodKind.fromTender(leg.tenderType),
        [_, _, ...] => PaymentMethodKind.split,
      },
      status: switch (order.status) {
        OrderStatus.partiallyRefunded => TransactionStatus.partiallyRefunded,
        OrderStatus.voided => TransactionStatus.voided,
        OrderStatus.paid => TransactionStatus.settled,
        OrderStatus.draft ||
        OrderStatus.locked ||
        OrderStatus.cancelled => TransactionStatus.unsettled,
      },
      amountMinor: order.totalMinor.minor,
    );
  }
}
