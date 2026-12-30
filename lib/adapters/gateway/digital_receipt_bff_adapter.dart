import 'package:dio/dio.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/digital_receipt_port.dart';

final class DigitalReceiptBffAdapter implements DigitalReceiptPort {
  DigitalReceiptBffAdapter({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<Result<DigitalReceiptSent>> sendReceipt({
    required String orderId,
    required Money amountMinor,
    required DigitalReceiptChannel channel,
    required String destination,
    required String railLabel,
  }) async {
    final trimmed = destination.trim();
    final validationError = validateDestination(channel: channel, destination: trimmed);
    if (validationError != null) {
      return Err<DigitalReceiptSent>(ResultError(message: validationError));
    }

    try {
      final response = await _dio.post<Map<String, Object?>>(
        '/v1/receipts/send',
        data: <String, Object?>{
          'orderId': orderId,
          'amountMinor': amountMinor.minor,
          'channel': channel.apiValue,
          'destination': trimmed,
          'railLabel': railLabel,
        },
      );
      final data = response.data;
      if (data == null) {
        return const Err<DigitalReceiptSent>(
          ResultError(message: 'Could not send digital receipt. Please try again.'),
        );
      }
      final rawDeliveryId = data['deliveryId'];
      final deliveryId = rawDeliveryId is String && rawDeliveryId.isNotEmpty
          ? rawDeliveryId
          : 'rcpt-$orderId';
      return Ok<DigitalReceiptSent>(
        DigitalReceiptSent(channel: channel, destination: trimmed, deliveryId: deliveryId),
      );
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map<String, Object?>) {
        final message = body['errorMessage'];
        if (message is String && message.trim().isNotEmpty) {
          return Err<DigitalReceiptSent>(ResultError(message: message.trim()));
        }
      }
      if (error.response?.statusCode == 400 || error.response?.statusCode == 422) {
        return const Err<DigitalReceiptSent>(
          ResultError(message: 'Please check the recipient details and try again.'),
        );
      }
      return const Err<DigitalReceiptSent>(
        ResultError(message: 'Unable to send receipt right now. Please try again.'),
      );
    } on FormatException {
      return const Err<DigitalReceiptSent>(
        ResultError(message: 'Invalid server response. Please try again.'),
      );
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
