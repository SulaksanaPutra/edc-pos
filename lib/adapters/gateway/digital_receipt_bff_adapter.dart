import 'package:dio/dio.dart';
import 'package:pos/ports/digital_receipt_port.dart';

final class DigitalReceiptBffAdapter implements DigitalReceiptPort {
  DigitalReceiptBffAdapter({Dio? dio}) : _dio = dio;

  final Dio? _dio;

  @override
  Future<DigitalReceiptResult> sendReceipt({
    required String orderId,
    required int amountMinor,
    required DigitalReceiptChannel channel,
    required String destination,
    required String railLabel,
  }) async {
    final trimmed = destination.trim();
    final validationError = validateDestination(channel: channel, destination: trimmed);
    if (validationError != null) {
      return DigitalReceiptFailure(validationError);
    }

    final dio = _dio;
    if (dio == null) {
      return DigitalReceiptSent(
        channel: channel,
        destination: trimmed,
        deliveryId: 'rcpt-offline-$orderId-${channel.apiValue.toLowerCase()}',
      );
    }

    try {
      final response = await dio.post<Map<String, Object?>>(
        '/v1/receipts/send',
        data: <String, Object?>{
          'orderId': orderId,
          'amountMinor': amountMinor,
          'channel': channel.apiValue,
          'destination': trimmed,
          'railLabel': railLabel,
        },
      );
      final data = response.data;
      if (data == null) {
        return const DigitalReceiptFailure('Could not send digital receipt. Please try again.');
      }
      final rawDeliveryId = data['deliveryId'];
      final deliveryId = rawDeliveryId is String && rawDeliveryId.isNotEmpty
          ? rawDeliveryId
          : 'rcpt-$orderId';
      return DigitalReceiptSent(channel: channel, destination: trimmed, deliveryId: deliveryId);
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return DigitalReceiptFailure(message.trim());
        }
      }
      if (error.response?.statusCode == 400 || error.response?.statusCode == 422) {
        return const DigitalReceiptFailure('Please check the recipient details and try again.');
      }
      return const DigitalReceiptFailure('Unable to send receipt right now. Please try again.');
    } on FormatException {
      return const DigitalReceiptFailure('Invalid server response. Please try again.');
    }
  }

  static String? validateDestination({
    required DigitalReceiptChannel channel,
    required String destination,
  }) {
    if (destination.isEmpty) {
      return 'Enter a ${channel.recipientLabel.toLowerCase()} to send the receipt.';
    }
    return switch (channel) {
      DigitalReceiptChannel.email =>
        _isValidEmail(destination) ? null : 'Enter a valid email address.',
      DigitalReceiptChannel.whatsapp || DigitalReceiptChannel.sms =>
        _isValidPhone(destination) ? null : 'Enter a valid phone number.',
    };
  }

  static bool _isValidEmail(String value) {
    final atIndex = value.indexOf('@');
    if (atIndex <= 0 || atIndex == value.length - 1) {
      return false;
    }
    final domain = value.substring(atIndex + 1);
    return domain.contains('.') && !domain.startsWith('.') && !domain.endsWith('.');
  }

  static bool _isValidPhone(String value) {
    final digitsOnly = value.replaceAll(RegExp('[^0-9]'), '');
    return digitsOnly.length >= 8 && digitsOnly.length <= 15;
  }
}
