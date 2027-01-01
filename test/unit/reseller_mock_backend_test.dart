import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

const String _komang = 'reseller-01';
const String _putri = 'reseller-02';

typedef _Reply = ({int status, Map<String, Object?> body});

final class _Backend {
  _Backend(this._upstream, this._simulator, this._dio);

  static Future<_Backend> start() async {
    final mockoon =
        jsonDecode(await File('tools/mockoon/bff_mockoon.json').readAsString())
            as Map<String, Object?>;
    final routes = (mockoon['routes']! as List<Object?>).cast<Map<String, Object?>>();
    String bodyOf(String endpoint) {
      final route = routes.firstWhere((entry) => entry['endpoint'] == endpoint);
      final responses = (route['responses']! as List<Object?>).cast<Map<String, Object?>>();
      return responses.firstWhere((entry) => entry['default'] == true)['body']! as String;
    }

    final states = <String, String>{};
    final upstream = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    upstream.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final path = request.uri.pathSegments;
      request.response.headers.contentType = ContentType.json;
      if (request.uri.path == '/v1/payments/authorize') {
        final id = 'qris-${(jsonDecode(body) as Map<String, Object?>)['orderId']}';
        states[id] = 'PENDING';
        request.response.write(jsonEncode({'gatewayIntentId': id, 'state': 'PENDING'}));
      } else if (path.contains('payments')) {
        final id = path[path.length - 2];
        if (path.last == 'trigger') {
          states[id] = 'PAID';
        } else if (path.last == 'refund') {
          states[id] = 'REVERSED';
        }
        request.response.write(jsonEncode({'gatewayIntentId': id, 'state': states[id]}));
      } else {
        request.response.write(bodyOf(request.uri.path.substring(1)));
      }
      await request.response.close();
    });

    final probe = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final port = probe.port;
    await probe.close();
    final simulator = await Process.start('node', <String>[
      'tools/simulator/server.mjs',
      '--host',
      '127.0.0.1',
      '--port',
      '$port',
      '--mockoon',
      'http://127.0.0.1:${upstream.port}',
    ]);
    await simulator.stdout
        .transform(utf8.decoder)
        .firstWhere((line) => line.contains('Simulator Lab running'))
        .timeout(const Duration(seconds: 20));
    return _Backend(
      upstream,
      simulator,
      Dio(
        BaseOptions(
          baseUrl: 'http://127.0.0.1:$port',
          headers: const <String, Object?>{'x-tenant-id': 'default'},
          validateStatus: (_) => true,
        ),
      ),
    );
  }

  final HttpServer _upstream;
  final Process _simulator;
  final Dio _dio;

  Future<void> stop() async {
    _dio.close(force: true);
    _simulator.kill();
    await _simulator.exitCode;
    await _upstream.close(force: true);
  }

  Future<_Reply> post(
    String path, [
    Map<String, Object?> data = const {},
    String? requestKey,
  ]) async {
    final response = await _dio.post<Map<String, Object?>>(
      path,
      data: data,
      options: Options(headers: <String, Object?>{'Idempotency-Key': ?requestKey}),
    );
    return (status: response.statusCode!, body: response.data!);
  }

  Future<_Reply> get(String path, {String? token}) async {
    final response = await _dio.get<Map<String, Object?>>(
      path,
      options: Options(
        headers: <String, Object?>{if (token != null) 'Authorization': 'Bearer $token'},
      ),
    );
    return (status: response.statusCode!, body: response.data!);
  }

  Future<List<Map<String, Object?>>> bookings() async =>
      (await _dio.get<List<Object?>>('/v1/bookings')).data!.cast<Map<String, Object?>>();

  Future<String> signIn(String code) async {
    final reply = await post('/v1/resellers/sessions', {'resellerCode': code, 'pin': '123456'});
    return reply.body['accessToken']! as String;
  }

  Future<String> startPayment(String orderId, int amountMinor, {String? resellerId}) async {
    final reply = await post('/v1/payments/authorize', {
      'orderId': orderId,
      'tenderType': 'qris',
      'amountMinor': amountMinor,
      'resellerId': ?resellerId,
    });
    return reply.body['gatewayIntentId']! as String;
  }

  Future<String> payFor(String orderId, int amountMinor, {String? resellerId}) async {
    final paymentId = await startPayment(orderId, amountMinor, resellerId: resellerId);
    await post('/__sim/payments/$paymentId/trigger', {'state': 'PAID'});
    return paymentId;
  }

  Future<_Reply> createBooking(String orderId, String paymentId, {String resellerId = _komang}) =>
      post('/v1/resellers/bookings', {
        'resellerId': resellerId,
        'orderId': orderId,
        'gatewayIntentId': paymentId,
        'guestName': 'Ayu Lestari',
        'scheduledAtMs': 1800000000000,
        'scheduledTimeLabel': '15 Jan 2027, 14:30 WITA',
        'notes': 'Window seat',
        'items': [
          {'sku': 'BEV-ESP', 'name': 'Double Espresso', 'unitPriceMinor': 400, 'quantity': 1},
        ],
      });
}

void main() {
  late _Backend backend;

  setUp(() async {
    HttpOverrides.global = null;
    backend = await _Backend.start();
  });

  tearDown(() => backend.stop());

  test('a reseller signs in with the right PIN only', () async {
    final refused = await backend.post('/v1/resellers/sessions', {
      'resellerCode': 'RS-001',
      'pin': '000000',
    });
    expect(refused.status, 401);

    final accepted = await backend.post('/v1/resellers/sessions', {
      'resellerCode': 'rs-001',
      'pin': '123456',
    });
    expect(accepted.status, 201);
    expect(accepted.body['resellerId'], _komang);

    final log = (await backend.get('/__sim/state')).body['logs'].toString();
    expect(log, isNot(contains('123456')));
    expect(log, isNot(contains(accepted.body['accessToken']! as String)));
  });

  test('one paid order creates one booking and one commission', () async {
    final paymentId = await backend.startPayment('RS-1', 1255, resellerId: _komang);
    final countBefore = (await backend.bookings()).length;

    final tooEarly = await backend.createBooking('RS-1', paymentId);
    expect(tooEarly.status, 409);
    expect(tooEarly.body['errorCode'], 'PAYMENT_NOT_COMPLETE');
    expect(await backend.bookings(), hasLength(countBefore));

    await backend.post('/__sim/payments/$paymentId/trigger', {'state': 'PAID'});
    final created = await backend.createBooking('RS-1', paymentId);
    final repeated = await backend.createBooking('RS-1', paymentId);
    expect(created.status, 201);
    expect(repeated.status, 200);
    expect(repeated.body, created.body);
    expect(created.body['remainingBalanceMinor'], 0);

    final bookings = await backend.bookings();
    expect(bookings, hasLength(countBefore + 1));
    expect(bookings.last['guestName'], 'Ayu Lestari');

    final token = await backend.signIn('RS-001');
    final sales = await backend.get('/v1/resellers/$_komang/sales', token: token);
    expect(sales.body['sales'], hasLength(1));
    expect(sales.body['todaySalesMinor'], 1255);
    expect(sales.body['todayCommissionMinor'], 126);
  });

  test('a refund reverses the commission once', () async {
    final paymentId = await backend.payFor('RS-1', 1000, resellerId: _komang);
    await backend.createBooking('RS-1', paymentId);
    final token = await backend.signIn('RS-001');

    for (var attempt = 0; attempt < 2; attempt++) {
      await backend.post('/v1/payments/$paymentId/refund', {'amountMinor': 400}, 'refund-1');
    }
    var sales = await backend.get('/v1/resellers/$_komang/sales', token: token);
    var sale = (sales.body['sales']! as List<Object?>).single! as Map<String, Object?>;
    expect(sale['status'], 'partially_refunded');
    expect(sale['commissionMinor'], 100);
    expect(sale['commissionReversedMinor'], 40);
    expect(sales.body['todayCommissionMinor'], 60);

    await backend.post('/v1/payments/$paymentId/refund', {'amountMinor': 600}, 'refund-2');
    sales = await backend.get('/v1/resellers/$_komang/sales', token: token);
    sale = (sales.body['sales']! as List<Object?>).single! as Map<String, Object?>;
    expect(sale['status'], 'refunded');
    expect(sale['commissionReversedMinor'], 100);
    expect(sales.body['todayCommissionMinor'], 0);
    expect((await backend.bookings()).last['status'], 'cancelled');
  });

  test('a reseller cannot see or use the sales of another reseller', () async {
    final paymentId = await backend.payFor('RS-1', 1000, resellerId: _komang);
    expect((await backend.createBooking('RS-1', paymentId, resellerId: _putri)).status, 403);
    expect((await backend.createBooking('OTHER', paymentId)).status, 403);
    await backend.createBooking('RS-1', paymentId);

    final putri = await backend.signIn('RS-002');
    expect((await backend.get('/v1/resellers/$_komang/sales', token: putri)).status, 403);
    expect((await backend.get('/v1/resellers/$_komang/sales')).status, 401);
    final own = await backend.get('/v1/resellers/$_putri/sales', token: putri);
    expect(own.body['sales'], isEmpty);
  });

  test('the bank total of the store leaves reseller payments out', () async {
    await backend.payFor('POS-1', 700);
    await backend.payFor('RS-1', 1000, resellerId: _komang);
    final summary = await backend.get('/v1/clearing/batches/BATCH-SIM-001/summary');
    expect(summary.body['qrisWalletTotalMinor'], 700);
  });
}
