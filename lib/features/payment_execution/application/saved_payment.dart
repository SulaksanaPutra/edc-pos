import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';

typedef SavedPaymentBuilder = Future<SavedPayment> Function(String idempotencyKey);

final class SavedPayment extends Equatable {
  const SavedPayment({required this.order, required this.lineItems, required this.leg});

  final Order order;
  final List<OrderLineItem> lineItems;
  final PaymentLeg leg;

  @override
  List<Object?> get props => <Object?>[order, lineItems, leg];
}
