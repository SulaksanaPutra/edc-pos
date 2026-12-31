import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/cloud_bff_gateway_adapter.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/payment_gateway_port.dart';

import 'support/store_money_fixtures.dart';

final class _MockHttpClientAdapter implements HttpClientAdapter {
  _MockHttpClientAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;
  final List<RequestOptions> capturedRequests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    capturedRequests.add(options);
    return _handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  Map<String, Object?> body, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      ...?headers,
    },
  );
}

void main() {
  group('CloudBffGatewayAdapter', () {
    FakeDualClock newClock() => FakeDualClock();

    test(
      'authorize sends integer IDR amount, Idempotency-Key header, and syncs RFC 7231 Date',
      () async {
        final serverDate = DateTime.utc(2026, 12, 23, 12, 30);
        final mockAdapter = _MockHttpClientAdapter((RequestOptions options) async {
          return _jsonResponse(
            <String, Object?>{
              'state': 'PAID',
              'serverEventSeq': 42,
              'gatewayIntentId': 'pi_001',
              'approvalCode': 'APP999',
            },
            headers: <String, List<String>>{
              'date': <String>[HttpDate.format(serverDate)],
            },
          );
        });
        final dio = Dio(BaseOptions(baseUrl: 'https://bff.example.invalid'))
          ..httpClientAdapter = mockAdapter;

        final clock = newClock();
        final adapter = CloudBffGatewayAdapter(
          storeSettings: const FixedStoreSettings(),
          dio: dio,
          clock: clock,
        );
        final result = await adapter.authorize(
          const GatewayPaymentRequest(
            orderId: 'ord-1',
            paymentLegId: 'leg-1',
            idempotencyKey: '01941234-5678-7abc-8def-0123456789ab',
            tenderType: TenderType.qris,
            amountMinor: Money(125000, idr),
            maskedCardHash: 'sha256:abc',
          ),
        );

        expect(result.state, PaymentLegState.paid);
        expect(result.serverEventSeq, 42);
        expect(result.gatewayIntentId, 'pi_001');
        expect(result.approvalCode, 'APP999');
        expect(clock.serverSyncedMs, serverDate.millisecondsSinceEpoch);

        final req = mockAdapter.capturedRequests.single;
        expect(req.method, 'POST');
        expect(req.path, '/v1/payments/authorize');
        expect(req.headers['Idempotency-Key'], '01941234-5678-7abc-8def-0123456789ab');
        final body = req.data as Map<String, Object?>;
        expect(body['amountMinor'], isA<int>());
        expect(body['amountMinor'], 125000);
        expect(body['currency'], 'IDR');
        expect(body['tenderType'], 'qris');
        expect(body['maskedCardHash'], 'sha256:abc');
      },
    );

    test('generates UUIDv7 Idempotency-Key when caller passes blank key', () async {
      final mockAdapter = _MockHttpClientAdapter((RequestOptions options) async {
        return _jsonResponse(<String, Object?>{
          'state': 'HELD',
          'serverEventSeq': 10,
          'gatewayIntentId': 'pi_hold_1',
        });
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://bff.example.invalid'))
        ..httpClientAdapter = mockAdapter;
      final adapter = CloudBffGatewayAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        clock: newClock(),
      );

      final result = await adapter.hold(
        const GatewayPaymentRequest(
          orderId: 'ord-2',
          paymentLegId: 'leg-2',
          idempotencyKey: '   ',
          tenderType: TenderType.edcCard,
          amountMinor: Money(50000, idr),
        ),
      );

      expect(result.state, PaymentLegState.held);
      final headerKey = mockAdapter.capturedRequests.single.headers['Idempotency-Key'] as String;
      expect(headerKey.length, 36);
      expect(headerKey[14], '7');
    });

    test(
      'commitHold, releaseHold, queryStatus, voidPayment, refundPayment, and clearing summary work',
      () async {
        final mockAdapter = _MockHttpClientAdapter((RequestOptions options) async {
          if (options.path.endsWith('/commit')) {
            return _jsonResponse(<String, Object?>{'state': 'PAID', 'serverEventSeq': 11});
          }
          if (options.path.endsWith('/release')) {
            return _jsonResponse(<String, Object?>{'state': 'REVERSED', 'serverEventSeq': 12});
          }
          if (options.path.endsWith('/status')) {
            return _jsonResponse(<String, Object?>{'state': 'SETTLED', 'serverEventSeq': 13});
          }
          if (options.path.endsWith('/void')) {
            return _jsonResponse(<String, Object?>{'state': 'REVERSED', 'serverEventSeq': 14});
          }
          if (options.path.endsWith('/refund')) {
            return _jsonResponse(<String, Object?>{'state': 'SETTLED', 'serverEventSeq': 15});
          }
          if (options.path.endsWith('/summary')) {
            return _jsonResponse(<String, Object?>{
              'batchId': 'BATCH-01',
              'cardTotalMinor': 300000,
              'qrisWalletTotalMinor': 150000,
            });
          }
          return _jsonResponse(<String, Object?>{'state': 'FAILED', 'serverEventSeq': 0});
        });
        final dio = Dio(BaseOptions(baseUrl: 'https://bff.example.invalid'))
          ..httpClientAdapter = mockAdapter;
        final adapter = CloudBffGatewayAdapter(
          storeSettings: const FixedStoreSettings(),
          dio: dio,
          clock: newClock(),
        );

        expect(
          (await adapter.commitHold(gatewayIntentId: 'pi_1', idempotencyKey: 'k1')).state,
          PaymentLegState.paid,
        );
        expect(
          (await adapter.releaseHold(gatewayIntentId: 'pi_1', idempotencyKey: 'k2')).state,
          PaymentLegState.reversed,
        );
        expect(
          (await adapter.queryStatus(idempotencyKey: 'k3', gatewayIntentId: 'pi_1')).state,
          PaymentLegState.settled,
        );
        expect(
          (await adapter.voidPayment(
            idempotencyKey: 'k4',
            gatewayIntentId: 'pi_1',
            reasonCode: 'CASHIER_ERROR',
          )).state,
          PaymentLegState.reversed,
        );
        expect(
          (await adapter.refundPayment(
            idempotencyKey: 'k5',
            gatewayIntentId: 'pi_1',
            amountMinor: const Money(25000, idr),
            reasonCode: 'ITEM_RETURN',
          )).state,
          PaymentLegState.settled,
        );
        final summary = await adapter.fetchClearingSummary('BATCH-01');
        expect(summary.cardTotalMinor, const Money(300000, idr));
        expect(summary.qrisWalletTotalMinor, const Money(150000, idr));
      },
    );

    test('maps timeout/5xx errors to unknownTimeout and sanitizes PANs in errorMessage', () async {
      final mockAdapter = _MockHttpClientAdapter((RequestOptions options) async {
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.receiveTimeout,
          message: 'Timeout for card 4811111111111114',
        );
      });
      final dio = Dio(BaseOptions(baseUrl: 'https://bff.example.invalid'))
        ..httpClientAdapter = mockAdapter;
      final adapter = CloudBffGatewayAdapter(
        storeSettings: const FixedStoreSettings(),
        dio: dio,
        clock: newClock(),
      );

      final result = await adapter.queryStatus(idempotencyKey: 'k-timeout');
      expect(result.state, PaymentLegState.unknownTimeout);
      expect(result.errorCode, 'GATEWAY_RECEIVE_TIMEOUT');
      expect(result.errorMessage, isNot(contains('4811111111111114')));
    });
  });
}
