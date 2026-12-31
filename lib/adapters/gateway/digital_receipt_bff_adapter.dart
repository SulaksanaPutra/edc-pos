import 'package:dio/dio.dart';
import 'package:pos/domain/enums/notice_code.dart';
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
      return Err<DigitalReceiptSent>(validationError);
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
        return Err<DigitalReceiptSent>(
          ResultError(
            code: NoticeCode.receiptSendFailed.wireValue,
            message: 'Could not send digital receipt. Please try again.',
          ),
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
      if (error.response?.statusCode == 400 || error.response?.statusCode == 422) {
        return Err<DigitalReceiptSent>(
          ResultError(
            code: NoticeCode.receiptRecipientInvalid.wireValue,
            message: 'Please check the recipient details and try again.',
          ),
        );
      }
      return Err<DigitalReceiptSent>(
        ResultError(
          code: NoticeCode.receiptSendFailed.wireValue,
          message: 'Unable to send receipt right now. Please try again.',
        ),
      );
    } on FormatException {
      return Err<DigitalReceiptSent>(
        ResultError(
          code: NoticeCode.receiptResponseInvalid.wireValue,
          message: 'Invalid server response. Please try again.',
        ),
      );
    }
  }

  static ResultError? validateDestination({
    required DigitalReceiptChannel channel,
    required String destination,
  }) {
    if (destination.isEmpty) {
      return ResultError(
        code: NoticeCode.receiptDestinationRequired.wireValue,
        message: 'Receipt destination is required.',
        subject: channel.apiValue,
      );
    }
    return switch (channel) {
      DigitalReceiptChannel.email =>
        _isValidEmail(destination)
            ? null
            : ResultError(
                code: NoticeCode.receiptEmailInvalid.wireValue,
                message: 'Enter a valid email address.',
              ),
      DigitalReceiptChannel.whatsapp || DigitalReceiptChannel.sms =>
        _isValidPhone(destination)
            ? null
            : ResultError(
                code: NoticeCode.receiptPhoneInvalid.wireValue,
                message: 'Enter a valid phone number.',
              ),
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
