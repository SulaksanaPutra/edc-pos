import 'package:equatable/equatable.dart';

enum DigitalReceiptChannel {
  whatsapp(
    apiValue: 'WHATSAPP',
    label: 'WhatsApp',
    recipientLabel: 'WhatsApp number',
    recipientHint: 'e.g. +628123456789',
  ),
  sms(
    apiValue: 'SMS',
    label: 'SMS',
    recipientLabel: 'Mobile number',
    recipientHint: 'e.g. +628123456789',
  ),
  email(
    apiValue: 'EMAIL',
    label: 'Email',
    recipientLabel: 'Email address',
    recipientHint: 'e.g. customer@example.com',
  );

  const DigitalReceiptChannel({
    required this.apiValue,
    required this.label,
    required this.recipientLabel,
    required this.recipientHint,
  });

  final String apiValue;
  final String label;
  final String recipientLabel;
  final String recipientHint;

  static DigitalReceiptChannel? fromLabel(String value) {
    final normalized = value.trim().toLowerCase();
    for (final channel in DigitalReceiptChannel.values) {
      if (channel.label.toLowerCase() == normalized ||
          channel.apiValue.toLowerCase() == normalized) {
        return channel;
      }
    }
    return null;
  }
}

sealed class DigitalReceiptResult extends Equatable {
  const DigitalReceiptResult();

  @override
  List<Object?> get props => const <Object?>[];
}

final class DigitalReceiptSent extends DigitalReceiptResult {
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

final class DigitalReceiptFailure extends DigitalReceiptResult {
  const DigitalReceiptFailure(this.message);

  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

abstract interface class DigitalReceiptPort {
  Future<DigitalReceiptResult> sendReceipt({
    required String orderId,
    required int amountMinor,
    required DigitalReceiptChannel channel,
    required String destination,
    required String railLabel,
  });
}
