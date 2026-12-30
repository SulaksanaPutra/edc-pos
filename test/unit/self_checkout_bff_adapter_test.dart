import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/gateway/self_checkout_bff_adapter.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/self_checkout_session.dart';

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
      adapter = SelfCheckoutBffAdapter(clock: clock, dio: dio);
    });

    test('starts session, scans valid item, and returns structured error on unknown SKU', () async {
      final start = await adapter.startSession(terminalId: 'KIOSK-01');
      expect(start.isOk, isTrue);
      final session = start.data!;
      expect(session.status, SelfCheckoutSessionStatus.active);
      expect(session.expiresAtMonotonicMs, greaterThan(clock.monotonicMs));

      final hit = await adapter.scanItem(sessionId: session.sessionId, barcode: 'BEV-ESP');
      expect(hit.isOk, isTrue);
      expect(hit.data?.name, 'Double Espresso');

      final miss = await adapter.scanItem(sessionId: session.sessionId, barcode: 'UNKNOWN-99');
      expect(miss.isOk, isFalse);
      expect(miss.error?.errorCode, 'ITEM_NOT_FOUND');
      expect(miss.error?.retryable, isTrue);
      expect(miss.error?.serverEpochMs, 1735000000000);

      final blank = await adapter.scanItem(sessionId: session.sessionId, barcode: '   ');
      expect(blank.isOk, isFalse);
      expect(blank.error?.errorCode, 'INVALID_BARCODE');
    });

    test('requests and resolves attendant assistance and completes session once', () async {
      final session = (await adapter.startSession(terminalId: 'KIOSK-01')).data!;

      final helped = await adapter.requestAssistance(
        sessionId: session.sessionId,
        reason: "Item Won't Scan",
      );
      expect(helped.isOk, isTrue);
      expect(helped.data?.status, SelfCheckoutSessionStatus.assistancePending);
      expect(helped.data?.assistanceRequested, isTrue);

      final resolved = await adapter.resolveAssistance(
        sessionId: session.sessionId,
        supervisorId: 'op-sup-01',
      );
      expect(resolved.isOk, isTrue);
      expect(resolved.data?.status, SelfCheckoutSessionStatus.active);
      expect(resolved.data?.assistanceRequested, isFalse);
      expect(resolved.data?.resolvedBySupervisorId, 'op-sup-01');

      final completed = await adapter.completeSession(
        sessionId: session.sessionId,
        orderId: '20261201001',
      );
      expect(completed.isOk, isTrue);
      expect(completed.data?.status, SelfCheckoutSessionStatus.completed);

      final duplicateComplete = await adapter.completeSession(sessionId: session.sessionId);
      expect(duplicateComplete.isOk, isFalse);
      expect(duplicateComplete.error?.errorCode, 'SESSION_NOT_ACTIVE');
    });
  });
}
