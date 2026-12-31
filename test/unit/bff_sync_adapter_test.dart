import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Variable;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/master_data_dao.dart';
import 'package:pos/adapters/database/daos/wal_dao.dart';
import 'package:pos/adapters/gateway/bff_sync_adapter.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/shift_session.dart';
import 'package:pos/domain/enums/batch_status.dart';
import 'package:pos/domain/enums/shift_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/ports/master_data_sync_port.dart';

import 'support/store_money_fixtures.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter({required this.handler});

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(Object body, {int statusCode = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: <String, List<String>>{
      Headers.contentTypeHeader: <String>[Headers.jsonContentType],
    },
  );
}

Map<String, Object?> _sampleTerminalConfig({String storeName = 'Kopi Nusantara'}) {
  return <String, Object?>{
    'terminalId': 'TERM-001',
    'storeName': storeName,
    'branchCode': 'JKT-01',
    'registerLabel': 'REG-01',
    'defaultFloatMinor': 1500000,
    'inventoryTrackingEnabled': true,
    'moneySettings': idrStoreMoney.toJson(),
  };
}

List<Map<String, Object?>> _sampleOperators() {
  return <Map<String, Object?>>[
    <String, Object?>{
      'id': '11111111-1111-1111-1111-111111111111',
      'displayName': 'Budi Santoso',
      'shortName': 'Budi',
      'role': 'staff',
      'pinHash': 'sha256:staff_demo',
      'isActive': true,
    },
  ];
}

List<Map<String, Object?>> _sampleCategories() {
  return <Map<String, Object?>>[
    <String, Object?>{'id': 'cat-bev', 'name': 'Beverages'},
  ];
}

List<Map<String, Object?>> _sampleCatalog({int price = 35000, String name = 'Es Kopi Susu'}) {
  return <Map<String, Object?>>[
    <String, Object?>{
      'id': '22222222-2222-2222-2222-222222222222',
      'sku': 'COF-001',
      'name': name,
      'category_id': 'cat-bev',
      'category_name': 'Beverages',
      'unitPriceMinor': price,
      'thumbnail_url': null,
      'isActive': true,
    },
  ];
}

void main() {
  group('BffSyncAdapter', () {
    test('provisionAndSyncMasterData emits progress stages and populates SQLite', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final wal = WalDao(db);
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3001'))
        ..httpClientAdapter = _StubHttpClientAdapter(
          handler: (options) async {
            return switch (options.path) {
              '/v1/terminal/config' => _jsonResponse(_sampleTerminalConfig()),
              '/v1/operators' => _jsonResponse(_sampleOperators()),
              '/v1/catalog/items' => _jsonResponse(_sampleCatalog()),
              '/v1/catalog/categories' => _jsonResponse(_sampleCategories()),
              _ => _jsonResponse(<String, Object?>{'error': 'not found'}, statusCode: 404),
            };
          },
        );
      final adapter = BffSyncAdapter(database: db, dio: dio, clock: FakeDualClock());
      addTearDown(adapter.dispose);

      final stages = <SyncStage>[];
      final sub = adapter.progressStream.listen((snapshot) => stages.add(snapshot.stage));
      addTearDown(sub.cancel);

      final result = await adapter.provisionAndSyncMasterData();
      await Future<void>.delayed(Duration.zero);

      expect(result.succeeded, isTrue);
      expect(result.usedOfflineCache, isFalse);
      expect(result.operatorCount, 1);
      expect(result.catalogItemCount, 1);
      expect(
        stages,
        containsAllInOrder(<SyncStage>[
          SyncStage.openingDatabase,
          SyncStage.fetchingTerminalConfig,
          SyncStage.fetchingOperators,
          SyncStage.fetchingCatalog,
          SyncStage.provisioningSqlite,
          SyncStage.completed,
        ]),
      );

      final config = await wal.getTerminalConfig();
      final ops = await wal.getActiveOperators();
      final items = await wal.getActiveCatalogItems();
      expect(config?.storeName, 'Kopi Nusantara');
      expect(ops.length, 1);
      expect(items.single.unitPriceMinor, const Money(35000, idr));
    });

    test(
      'hardRepopulateDatabase wipes shift/stale rows in FK-safe order and repopulates',
      () async {
        final db = PosDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final wal = WalDao(db);
        var catalogPrice = 35000;
        var failApi = false;
        final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3001'))
          ..httpClientAdapter = _StubHttpClientAdapter(
            handler: (options) async {
              if (failApi) {
                throw DioException(requestOptions: options, message: 'Offline');
              }
              return switch (options.path) {
                '/v1/terminal/config' => _jsonResponse(_sampleTerminalConfig()),
                '/v1/operators' => _jsonResponse(_sampleOperators()),
                '/v1/catalog/items' => _jsonResponse(_sampleCatalog(price: catalogPrice)),
                '/v1/catalog/categories' => _jsonResponse(_sampleCategories()),
                _ => _jsonResponse(<String, Object?>{'error': 'not found'}, statusCode: 404),
              };
            },
          );
        final adapter = BffSyncAdapter(database: db, dio: dio, clock: FakeDualClock());
        addTearDown(adapter.dispose);

        await adapter.provisionAndSyncMasterData();
        await wal.saveShiftSession(
          const ShiftSession(
            id: 'shift-1',
            terminalId: 'TERM-001',
            batchNumber: 1,
            batchStatus: BatchStatus.open,
            ownerOperatorId: '11111111-1111-1111-1111-111111111111',
            activeOperatorId: '11111111-1111-1111-1111-111111111111',
            openingFloatMinor: Money(1500000, idr),
            status: ShiftStatus.open,
            openedAtServerMs: 1000,
            openedAtMonotonicMs: 1000,
          ),
        );
        expect(await wal.getActiveShift(), isNotNull);

        failApi = true;
        final failed = await adapter.hardRepopulateDatabase();
        expect(failed.succeeded, isFalse);
        expect(await wal.getActiveShift(), isNotNull);

        failApi = false;
        catalogPrice = 42000;
        final repopulated = await adapter.hardRepopulateDatabase();
        expect(repopulated.succeeded, isTrue);
        expect(repopulated.wasHardRepopulate, isTrue);
        expect(await wal.getActiveShift(), isNull);
        final items = await wal.getActiveCatalogItems();
        expect(items.single.unitPriceMinor, const Money(42000, idr));
      },
    );

    test('realtime sync uses SSE when available and triggers incremental sync on event', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final wal = WalDao(db);
      final sseController = StreamController<Uint8List>();
      addTearDown(sseController.close);

      var catalogPrice = 35000;
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3001'))
        ..httpClientAdapter = _StubHttpClientAdapter(
          handler: (options) async {
            if (options.path == '/v1/sync/events') {
              return ResponseBody(
                sseController.stream,
                200,
                headers: const <String, List<String>>{
                  Headers.contentTypeHeader: <String>['text/event-stream'],
                },
              );
            }
            return switch (options.path) {
              '/v1/terminal/config' => _jsonResponse(_sampleTerminalConfig()),
              '/v1/operators' => _jsonResponse(_sampleOperators()),
              '/v1/catalog/items' => _jsonResponse(_sampleCatalog(price: catalogPrice)),
              '/v1/catalog/categories' => _jsonResponse(_sampleCategories()),
              _ => _jsonResponse(<String, Object?>{'error': 'not found'}, statusCode: 404),
            };
          },
        );

      final adapter = BffSyncAdapter(database: db, dio: dio, clock: FakeDualClock());
      addTearDown(adapter.dispose);

      await adapter.provisionAndSyncMasterData();
      final dataChangedCompleter = Completer<SyncResult>();
      final sub = adapter.dataChangedStream.listen((event) {
        if (!dataChangedCompleter.isCompleted) {
          dataChangedCompleter.complete(event);
        }
      });
      addTearDown(sub.cancel);

      adapter.startRealtimeSync(pollInterval: const Duration(seconds: 60));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(adapter.currentRealtimeStatus.transport, RealtimeSyncTransport.sse);

      catalogPrice = 48000;
      sseController.add(
        Uint8List.fromList(utf8.encode('event: catalog.updated\ndata: {"v":2}\n\n')),
      );

      final syncResult = await dataChangedCompleter.future.timeout(const Duration(seconds: 2));
      expect(syncResult.succeeded, isTrue);
      final items = await wal.getActiveCatalogItems();
      expect(items.single.unitPriceMinor, const Money(48000, idr));
    });

    test('realtime sync falls back to auto-polling when SSE endpoint returns 404', () async {
      final db = PosDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final wal = WalDao(db);
      var catalogPrice = 35000;
      final dio = Dio(BaseOptions(baseUrl: 'http://localhost:3001'))
        ..httpClientAdapter = _StubHttpClientAdapter(
          handler: (options) async {
            if (options.path == '/v1/sync/events') {
              return _jsonResponse(<String, Object?>{'error': 'not found'}, statusCode: 404);
            }
            return switch (options.path) {
              '/v1/terminal/config' => _jsonResponse(_sampleTerminalConfig()),
              '/v1/operators' => _jsonResponse(_sampleOperators()),
              '/v1/catalog/items' => _jsonResponse(_sampleCatalog(price: catalogPrice)),
              '/v1/catalog/categories' => _jsonResponse(_sampleCategories()),
              _ => _jsonResponse(<String, Object?>{'error': 'not found'}, statusCode: 404),
            };
          },
        );

      final adapter = BffSyncAdapter(database: db, dio: dio, clock: FakeDualClock());
      addTearDown(adapter.dispose);

      await adapter.provisionAndSyncMasterData();
      catalogPrice = 51000;

      final polled = Completer<SyncResult>();
      final sub = adapter.dataChangedStream.listen((res) {
        if (!polled.isCompleted) {
          polled.complete(res);
        }
      });
      addTearDown(sub.cancel);

      adapter.startRealtimeSync(pollInterval: const Duration(milliseconds: 80));
      await polled.future.timeout(const Duration(seconds: 2));

      expect(adapter.currentRealtimeStatus.transport, RealtimeSyncTransport.polling);
      final items = await wal.getActiveCatalogItems();
      expect(items.single.unitPriceMinor, const Money(51000, idr));
    });

    test(
      'ensureGuestSelfCheckoutReady seeds hidden guest operator without polluting active staff',
      () async {
        final db = PosDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final wal = WalDao(db);
        final adapter = BffSyncAdapter(database: db, dio: Dio(), clock: FakeDualClock());
        addTearDown(adapter.dispose);
        expect(await adapter.ensureGuestSelfCheckoutReady(), isNull);

        await seedStore(db);
        final config = (await adapter.ensureGuestSelfCheckoutReady())!;
        expect(config, idrTerminalConfig);

        final activeStaff = await wal.getActiveOperators();
        expect(activeStaff, isEmpty);

        await db.customInsert(
          'INSERT INTO shift_sessions ( '
          'id, terminal_id, batch_number, batch_status, owner_operator_id, '
          'active_operator_id, currency_code, opening_float_minor, status, opened_at_server_ms, '
          'opened_at_monotonic_ms '
          ") VALUES ('guest-shift-1', ?, 1, 'OPEN', ?, ?, 'IDR', 0, 'OPEN', 1000, 1000)",
          variables: <Variable<Object>>[
            Variable.withString(config.terminalId),
            Variable.withString(MasterDataDao.guestOperatorId),
            Variable.withString(MasterDataDao.guestOperatorId),
          ],
        );

        final reentered = await adapter.ensureGuestSelfCheckoutReady();
        expect(reentered, config);
      },
    );
  });
}
