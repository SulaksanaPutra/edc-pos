import 'package:equatable/equatable.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';

enum DigitalReceiptChannel {
  whatsapp(apiValue: 'WHATSAPP', label: 'WhatsApp'),
  sms(apiValue: 'SMS', label: 'SMS'),
  email(apiValue: 'EMAIL', label: 'Email');

  const DigitalReceiptChannel({required this.apiValue, required this.label});

  final String apiValue;
  final String label;
}

final class DigitalReceiptSent extends Equatable {
  const DigitalReceiptSent({
    required this.channel,
    required this.destination,
    required this.deliveryId,
  });

  final DigitalReceiptChannel channel;
  final String destination;
  final String deliveryId;

  @override
  List<Object?> get props => <Object?>[channel, destination, deliveryId];
}

abstract interface class DigitalReceiptPort {
  Future<Result<DigitalReceiptSent>> sendReceipt({
    required String orderId,
    required Money amountMinor,
    required DigitalReceiptChannel channel,
    required String destination,
    required String railLabel,
  });
}
