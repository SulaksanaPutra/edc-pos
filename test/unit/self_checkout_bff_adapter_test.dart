import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/self_checkout_session.dart';
import 'package:pos/domain/value_objects/result.dart';

import 'support/store_money_fixtures.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this._handler);

  final Future<ResponseBody> Function(RequestOptions options) _handler;

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => _handler(options);
}

ResponseBody _jsonResponse(Map<String, Object?> body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: const <String, List<String>>{
      Headers.contentTypeHeader: <String>['application/json'],
    },
  );
}

void main() {
  group('SelfCheckoutBffAdapter', () {
    late FakeDualClock clock;
    late SelfCheckoutBffAdapter adapter;
    late Map<String, String> sessionStatus;
    var counter = 0;

    setUp(() {
      clock = FakeDualClock(initialMonotonicMs: 5000);
      sessionStatus = <String, String>{};
      counter = 0;
      final dio = Dio(BaseOptions(baseUrl: 'https://bff.test'))
        ..httpClientAdapter = _StubHttpClientAdapter((options) async {
          if (options.path == '/v1/self-checkout/sessions') {
            counter += 1;
            final sessionId = 'sco-KIOSK-01-$counter';
            sessionStatus[sessionId] = 'ACTIVE';
            return _jsonResponse(<String, Object?>{
              'sessionId': sessionId,
              'terminalId': 'KIOSK-01',
              'status': 'ACTIVE',
              'createdAtServerMs': clock.serverSyncedMs,
              'ttlMs': 900000,
              'assistanceRequested': false,
            });
          }
          if (options.path.endsWith('/scan')) {
            final data = options.data! as Map<String, Object?>;
            final barcode = data['barcode'] as String?;
            if (barcode == 'BEV-ESP') {
              return _jsonResponse(<String, Object?>{
                'item': <String, Object?>{
                  'id': 'cat-1',
                  'sku': 'BEV-ESP',
                  'name': 'Double Espresso',
                  'category_id': 'cat-bev',
                  'category_name': 'Beverages',
                  'unitPriceMinor': 32000,
                },
              });
            }
            if (barcode == 'NO-PRICE') {
              return _jsonResponse(<String, Object?>{
                'item': <String, Object?>{'id': 'cat-2', 'sku': 'NO-PRICE', 'name': 'No price'},
              });
            }
            throw DioException(
              requestOptions: options,
              response: Response<Map<String, Object?>>(
                requestOptions: options,
                statusCode: 404,
                data: <String, Object?>{
                  'errorCode': 'ITEM_NOT_FOUND',
                  'errorMessage': 'We could not find that item.',
                  'retryable': true,
                  'serverEpochMs': 1735000000000,
                },
              ),
            );
          }
          if (options.path.endsWith('/assistance')) {
            final data = options.data! as Map<String, Object?>;
            final action = data['action'] as String?;
            final sessionId = options.path.split('/')[4];
            if (action == 'REQUEST') {
              sessionStatus[sessionId] = 'ASSISTANCE_PENDING';
              return _jsonResponse(<String, Object?>{
                'sessionId': sessionId,
                'terminalId': 'KIOSK-01',
                'status': 'ASSISTANCE_PENDING',
                'createdAtServerMs': clock.serverSyncedMs,
                'ttlMs': 900000,
                'assistanceRequested': true,
                'assistanceReason': data['reason'],
              });
            }
            sessionStatus[sessionId] = 'ACTIVE';
            return _jsonResponse(<String, Object?>{
              'sessionId': sessionId,
              'terminalId': 'KIOSK-01',
              'status': 'ACTIVE',
              'createdAtServerMs': clock.serverSyncedMs,
              'ttlMs': 900000,
              'assistanceRequested': false,
              'resolvedBySupervisorId': data['supervisorId'],
            });
          }
          if (options.path.endsWith('/complete')) {
            final sessionId = options.path.split('/')[4];
            if (sessionStatus[sessionId] == 'COMPLETED') {
              throw DioException(
                requestOptions: options,
                response: Response<Map<String, Object?>>(
                  requestOptions: options,
                  statusCode: 409,
                  data: <String, Object?>{
                    'errorCode': 'SESSION_NOT_ACTIVE',
                    'errorMessage': 'Session is already closed.',
                    'retryable': false,
                    'serverEpochMs': 1735000000000,
                  },
                ),
              );
            }
            sessionStatus[sessionId] = 'COMPLETED';
            return _jsonResponse(<String, Object?>{
              'sessionId': sessionId,
              'terminalId': 'KIOSK-01',
              'status': 'COMPLETED',
              'createdAtServerMs': clock.serverSyncedMs,
              'ttlMs': 900000,
              'assistanceRequested': false,
            });
          }
          return _jsonResponse(<String, Object?>{}, statusCode: 404);
        });
      adapter = SelfCheckoutBffAdapter(
        storeSettings: const FixedStoreSettings(),
        clock: clock,
        dio: dio,
      );
    });

    test('starts session, scans valid item, and returns structured error on unknown SKU', () async {
      final start = await adapter.startSession(terminalId: 'KIOSK-01');
      expect(start, isA<Ok<SelfCheckoutSession>>());
      final session = (start as Ok<SelfCheckoutSession>).value;
      expect(session.status, SelfCheckoutSessionStatus.active);
      expect(session.expiresAtMonotonicMs, greaterThan(clock.monotonicMs));

      final hit = await adapter.scanItem(sessionId: session.sessionId, barcode: 'BEV-ESP');
      expect(hit, isA<Ok<CatalogItem>>());
      expect((hit as Ok<CatalogItem>).value.name, 'Double Espresso');

      final miss = await adapter.scanItem(sessionId: session.sessionId, barcode: 'UNKNOWN-99');
      expect(miss, isA<Err<CatalogItem>>());
      final missError = (miss as Err<CatalogItem>).error;
      expect(missError.code, 'ITEM_NOT_FOUND');
      expect(missError.retryable, isTrue);
      expect(missError.serverEpochMs, 1735000000000);

      final blank = await adapter.scanItem(sessionId: session.sessionId, barcode: '   ');
      expect(blank, isA<Err<CatalogItem>>());
      expect((blank as Err<CatalogItem>).error.code, 'INVALID_BARCODE');
    });

    test('requests and resolves attendant assistance and completes session once', () async {
      final start = await adapter.startSession(terminalId: 'KIOSK-01');
      final session = (start as Ok<SelfCheckoutSession>).value;

      final helped = await adapter.requestAssistance(
        sessionId: session.sessionId,
        reason: "Item Won't Scan",
      );
      expect(helped, isA<Ok<SelfCheckoutSession>>());
      final helpedSession = (helped as Ok<SelfCheckoutSession>).value;
      expect(helpedSession.status, SelfCheckoutSessionStatus.assistancePending);
      expect(helpedSession.assistanceRequested, isTrue);

      final resolved = await adapter.resolveAssistance(
        sessionId: session.sessionId,
        supervisorId: 'op-sup-01',
      );
      expect(resolved, isA<Ok<SelfCheckoutSession>>());
      final resolvedSession = (resolved as Ok<SelfCheckoutSession>).value;
      expect(resolvedSession.status, SelfCheckoutSessionStatus.active);
      expect(resolvedSession.assistanceRequested, isFalse);
      expect(resolvedSession.resolvedBySupervisorId, 'op-sup-01');

      final completed = await adapter.completeSession(
        sessionId: session.sessionId,
        orderId: '20261201001',
      );
      expect(completed, isA<Ok<SelfCheckoutSession>>());
      expect(
        (completed as Ok<SelfCheckoutSession>).value.status,
        SelfCheckoutSessionStatus.completed,
      );

      final duplicateComplete = await adapter.completeSession(sessionId: session.sessionId);
      expect(duplicateComplete, isA<Err<SelfCheckoutSession>>());
      expect((duplicateComplete as Err<SelfCheckoutSession>).error.code, 'SESSION_NOT_ACTIVE');
    });

    test('scanItem rejects an item without a price', () async {
      final result = await adapter.scanItem(sessionId: 'S-1', barcode: 'NO-PRICE');
      expect(result, isA<Err<CatalogItem>>());
    });
  });
}
