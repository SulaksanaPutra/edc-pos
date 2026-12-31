import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/digital_receipt_bff_adapter.dart';
import 'package:pos/domain/enums/notice_code.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/domain/value_objects/result.dart';
import 'package:pos/ports/digital_receipt_port.dart';

import 'support/store_money_fixtures.dart';

class _StubHttpAdapter implements HttpClientAdapter {
  _StubHttpAdapter(this._handler);

  final ResponseBody Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    return _handler(options);
  }
}

void main() {
  test('validates email and phone destinations locally before calling API', () async {
    var called = false;
    final dio = Dio()
      ..httpClientAdapter = _StubHttpAdapter((_) {
        called = true;
        return ResponseBody.fromString('{}', 200);
      });
    final adapter = DigitalReceiptBffAdapter(dio: dio);

    final badEmail = await adapter.sendReceipt(
      orderId: '20261229001',
      amountMinor: const Money(100000, idr),
      channel: DigitalReceiptChannel.email,
      destination: 'not-an-email',
      railLabel: 'QRIS',
    );
    expect(badEmail, isA<Err<DigitalReceiptSent>>());
    expect(called, isFalse);

    final badPhone = await adapter.sendReceipt(
      orderId: '20261229001',
      amountMinor: const Money(100000, idr),
      channel: DigitalReceiptChannel.whatsapp,
      destination: '123',
      railLabel: 'QRIS',
    );
    expect(badPhone, isA<Err<DigitalReceiptSent>>());
    expect(called, isFalse);
  });

  test('posts to /v1/receipts/send and returns Ok(DigitalReceiptSent) on 200', () async {
    RequestOptions? captured;
    final dio = Dio()
      ..httpClientAdapter = _StubHttpAdapter((options) {
        captured = options;
        return ResponseBody.fromString(
          jsonEncode(<String, Object?>{
            'deliveryId': 'rcpt-abc123',
            'orderId': '20261229003',
            'channel': 'EMAIL',
            'destination': 'buyer@example.com',
            'status': 'QUEUED',
          }),
          200,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });
    final adapter = DigitalReceiptBffAdapter(dio: dio);

    final result = await adapter.sendReceipt(
      orderId: '20261229003',
      amountMinor: const Money(195360, idr),
      channel: DigitalReceiptChannel.email,
      destination: 'buyer@example.com',
      railLabel: 'QRIS',
    );

    expect(captured?.method, 'POST');
    expect(captured?.path, '/v1/receipts/send');
    expect(
      result,
      const Ok<DigitalReceiptSent>(
        DigitalReceiptSent(
          channel: DigitalReceiptChannel.email,
          destination: 'buyer@example.com',
          deliveryId: 'rcpt-abc123',
        ),
      ),
    );
  });

  test('maps a 400 response to a coded error instead of server text', () async {
    final dio = Dio()
      ..httpClientAdapter = _StubHttpAdapter((_) {
        return ResponseBody.fromString(
          jsonEncode(<String, Object?>{'errorMessage': 'internal validator failure'}),
          400,
          headers: <String, List<String>>{
            Headers.contentTypeHeader: <String>['application/json'],
          },
        );
      });
    final adapter = DigitalReceiptBffAdapter(dio: dio);

    final result = await adapter.sendReceipt(
      orderId: '20261229003',
      amountMinor: const Money(195360, idr),
      channel: DigitalReceiptChannel.sms,
      destination: '+628123456789',
      railLabel: 'Cash',
    );

    expect(
      result,
      Err<DigitalReceiptSent>(
        ResultError(
          code: NoticeCode.receiptRecipientInvalid.wireValue,
          message: 'Please check the recipient details and try again.',
        ),
      ),
    );
  });

  test('returns Err when API connection fails', () async {
    final dio = Dio()
      ..httpClientAdapter = _StubHttpAdapter((options) {
        throw DioException(requestOptions: options, type: DioExceptionType.connectionError);
      });
    final adapter = DigitalReceiptBffAdapter(dio: dio);
    final result = await adapter.sendReceipt(
      orderId: '20261229003',
      amountMinor: const Money(195360, idr),
      channel: DigitalReceiptChannel.whatsapp,
      destination: '+628123456789',
      railLabel: 'QRIS',
    );
    expect(result, isA<Err<DigitalReceiptSent>>());
  });
}
