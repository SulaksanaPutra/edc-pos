import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/adapters/database/daos/master_data_dao.dart';
import 'package:pos/adapters/database/wal_repository_exceptions.dart';
import 'package:pos/adapters/gateway/bff_image_url_mapper.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/catalog_item_category.dart';
import 'package:pos/domain/entities/operator.dart';
import 'package:pos/domain/entities/terminal_config.dart';
import 'package:pos/domain/value_objects/currency.dart';
import 'package:pos/ports/master_data_sync_port.dart';

final class BffSyncAdapter implements MasterDataSyncPort {
  BffSyncAdapter({
    required PosDatabase database,
    required Dio dio,
    DualClock? clock,
    String sseEndpointPath = '/v1/sync/events',
  }) : _dio = dio,
       _db = database,
       _dao = MasterDataDao(database),
       _clock = clock,
       _sseEndpointPath = sseEndpointPath;

  final Dio _dio;
  final PosDatabase _db;
  final MasterDataDao _dao;
  final DualClock? _clock;
  final String _sseEndpointPath;

  final StreamController<SyncProgressSnapshot> _progressController =
      StreamController<SyncProgressSnapshot>.broadcast();
  final StreamController<RealtimeSyncStatus> _statusController =
      StreamController<RealtimeSyncStatus>.broadcast();
  final StreamController<SyncResult> _dataChangedController =
      StreamController<SyncResult>.broadcast();

  RealtimeSyncStatus _realtimeStatus = const RealtimeSyncStatus.initial();
  Future<SyncResult>? _inFlightSync;
  CancelToken? _sseCancelToken;
  StreamSubscription<String>? _sseLineSubscription;
  Timer? _pollTimer;
  Duration _pollInterval = const Duration(seconds: 30);
  bool _realtimeRunning = false;
  bool _disposed = false;

  static const int _totalProvisionSteps = 5;

  @override
  Stream<SyncProgressSnapshot> get progressStream => _progressController.stream;

  @override
  Stream<RealtimeSyncStatus> get realtimeStatusStream => _statusController.stream;

  @override
  Stream<SyncResult> get dataChangedStream => _dataChangedController.stream;

  @override
  RealtimeSyncStatus get currentRealtimeStatus => _realtimeStatus;

  @override
  bool get isRemoteConfigured => true;

  @override
  Operator get guestSelfCheckoutOperator => MasterDataDao.guestOperator;

  @override
  Future<TerminalConfig?> ensureGuestSelfCheckoutReady() => _dao.ensureGuestSelfCheckoutReady();

  int get _nowMs => _clock?.serverSyncedMs ?? 0;

  void _emitProgress(SyncProgressSnapshot snapshot) {
    if (!_disposed && !_progressController.isClosed) {
      _progressController.add(snapshot);
    }
  }

  void _updateRealtimeStatus(RealtimeSyncStatus next) {
    _realtimeStatus = next;
    if (!_disposed && !_statusController.isClosed) {
      _statusController.add(next);
    }
  }

  void _emitDataChanged(SyncResult result) {
    if (!_disposed && !_dataChangedController.isClosed) {
      _dataChangedController.add(result);
    }
  }

  @override
  Future<SyncResult> provisionAndSyncMasterData() async {
    _emitProgress(
      const SyncProgressSnapshot(
        stage: SyncStage.openingDatabase,
        message: 'Opening encrypted SQLite database and verifying WAL...',
        completedSteps: 1,
        totalSteps: _totalProvisionSteps,
      ),
    );
    await _db.readPragmaSnapshot();

    return _runSyncInternal(dio: _dio, hardRepopulate: false, emitDetailedProgress: true);
  }

  @override
  Future<SyncResult> syncMasterData() async {
    final existing = _inFlightSync;
    if (existing != null) {
      return existing;
    }
    final future = _runSyncInternal(dio: _dio, hardRepopulate: false, emitDetailedProgress: false);
    _inFlightSync = future;
    try {
      return await future;
    } finally {
      _inFlightSync = null;
    }
  }

  @override
  Future<SyncResult> hardRepopulateDatabase() async {
    final dio = _dio;

    final existing = _inFlightSync;
    if (existing != null) {
      await existing;
    }
    final future = _runSyncInternal(dio: dio, hardRepopulate: true, emitDetailedProgress: true);
    _inFlightSync = future;
    try {
      return await future;
    } finally {
      _inFlightSync = null;
    }
  }

  Future<SyncResult> _runSyncInternal({
    required Dio dio,
    required bool hardRepopulate,
    required bool emitDetailedProgress,
  }) async {
    _updateRealtimeStatus(_realtimeStatus.copyWith(isSyncing: true, clearLastError: true));
    try {
      if (emitDetailedProgress) {
        _emitProgress(
          const SyncProgressSnapshot(
            stage: SyncStage.fetchingTerminalConfig,
            message: 'Fetching terminal configuration from BFF API...',
            completedSteps: 2,
            totalSteps: _totalProvisionSteps,
          ),
        );
      }
      final configRes = await dio.get<Map<String, Object?>>('/v1/terminal/config');
      final configData = configRes.data;
      if (configData == null) {
        throw const FormatException('Missing terminal configuration');
      }
      final config = TerminalConfig.fromJson(configData);

      if (emitDetailedProgress) {
        _emitProgress(
          const SyncProgressSnapshot(
            stage: SyncStage.fetchingOperators,
            message: 'Fetching active operators from BFF API...',
            completedSteps: 3,
            totalSteps: _totalProvisionSteps,
          ),
        );
      }
      final opsRes = await dio.get<List<Object?>>('/v1/operators');
      final operators = _parseOperators(opsRes.data);

      if (emitDetailedProgress) {
        _emitProgress(
          SyncProgressSnapshot(
            stage: SyncStage.fetchingCatalog,
            message: 'Fetching product catalog from BFF API...',
            completedSteps: 4,
            totalSteps: _totalProvisionSteps,
            operatorCount: operators.length,
          ),
        );
      }
      final catRes = await dio.get<List<Object?>>('/v1/catalog/items');
      final catalogItems = _parseCatalogItems(catRes.data, config.moneySettings.currency);
      final categoriesRes = await dio.get<List<Object?>>('/v1/catalog/categories');
      final categories = _parseCategories(categoriesRes.data);

      if (emitDetailedProgress) {
        _emitProgress(
          SyncProgressSnapshot(
            stage: SyncStage.provisioningSqlite,
            message: hardRepopulate
                ? 'Wiping and repopulating SQLite tables...'
                : 'Provisioning SQLite cache...',
            completedSteps: 5,
            totalSteps: _totalProvisionSteps,
            operatorCount: operators.length,
            catalogItemCount: catalogItems.length,
          ),
        );
      }

      if (hardRepopulate) {
        await _dao.hardRepopulateMasterData(
          config: config,
          operators: operators,
          categories: categories,
          catalogItems: catalogItems,
        );
      } else {
        await _dao.upsertMasterData(
          config: config,
          operators: operators,
          categories: categories,
          catalogItems: catalogItems,
        );
      }

      final result = SyncResult(
        succeeded: true,
        usedOfflineCache: false,
        operatorCount: operators.length,
        catalogItemCount: catalogItems.length,
        syncedAtMs: _nowMs,
        wasHardRepopulate: hardRepopulate,
      );

      if (emitDetailedProgress) {
        _emitProgress(
          SyncProgressSnapshot(
            stage: SyncStage.completed,
            message: hardRepopulate
                ? 'SQLite hard repopulate completed (${catalogItems.length} items).'
                : 'SQLite database provisioned (${catalogItems.length} items).',
            completedSteps: _totalProvisionSteps,
            totalSteps: _totalProvisionSteps,
            operatorCount: operators.length,
            catalogItemCount: catalogItems.length,
          ),
        );
      }

      _updateRealtimeStatus(
        _realtimeStatus.copyWith(
          isSyncing: false,
          lastSyncedAtMs: result.syncedAtMs,
          syncCount: _realtimeStatus.syncCount + 1,
          clearLastError: true,
        ),
      );
      _emitDataChanged(result);
      return result;
    } on DioException catch (error) {
      return _handleSyncError(
        errorMessage: _syncFailureMessage(error),
        hardRepopulate: hardRepopulate,
        emitDetailedProgress: emitDetailedProgress,
      );
    } on StoreCurrencyChangedException catch (error) {
      return _handleSyncError(
        errorMessage: error.toString(),
        hardRepopulate: hardRepopulate,
        emitDetailedProgress: emitDetailedProgress,
      );
    } on FormatException catch (error) {
      return _handleSyncError(
        errorMessage: 'Malformed API response: ${error.message}',
        hardRepopulate: hardRepopulate,
        emitDetailedProgress: emitDetailedProgress,
      );
    }
  }

  static String _syncFailureMessage(DioException error) {
    final isTimeout = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => true,
      DioExceptionType.badCertificate ||
      DioExceptionType.badResponse ||
      DioExceptionType.cancel ||
      DioExceptionType.connectionError ||
      DioExceptionType.unknown => error.response?.statusCode == 504,
    };
    return isTimeout ? 'BFF API timed out.' : 'BFF API unreachable.';
  }

  Future<SyncResult> _handleSyncError({
    required String errorMessage,
    required bool hardRepopulate,
    required bool emitDetailedProgress,
  }) async {
    final counts = await _dao.readMasterDataCounts();
    final hasCache = counts.hasTerminalConfig || counts.catalogItemCount > 0;
    final stage = hardRepopulate ? SyncStage.failed : SyncStage.offlineFallback;
    if (emitDetailedProgress) {
      _emitProgress(
        SyncProgressSnapshot(
          stage: stage,
          message: hardRepopulate
              ? 'Hard repopulate failed. Existing SQLite data was preserved.'
              : hasCache
              ? 'API unreachable. Using local SQLite cache.'
              : 'API unreachable. No cached data found yet.',
          completedSteps: _totalProvisionSteps,
          totalSteps: _totalProvisionSteps,
          operatorCount: counts.operatorCount,
          catalogItemCount: counts.catalogItemCount,
          errorMessage: errorMessage,
        ),
      );
    }
    _updateRealtimeStatus(_realtimeStatus.copyWith(isSyncing: false, lastError: errorMessage));
    return SyncResult(
      succeeded: !hardRepopulate && hasCache,
      usedOfflineCache: true,
      operatorCount: counts.operatorCount,
      catalogItemCount: counts.catalogItemCount,
      syncedAtMs: _nowMs,
      wasHardRepopulate: hardRepopulate,
      errorMessage: errorMessage,
    );
  }

  List<Operator> _parseOperators(List<Object?>? opsData) {
    if (opsData == null) {
      return const <Operator>[];
    }
    final result = <Operator>[];
    for (final raw in opsData) {
      if (raw is Map<String, Object?>) {
        result.add(Operator.fromJson(raw));
      }
    }
    return result;
  }

  List<CatalogItemCategory> _parseCategories(List<Object?>? categoriesData) {
    if (categoriesData == null) {
      return const <CatalogItemCategory>[];
    }
    final result = <CatalogItemCategory>[];
    for (final raw in categoriesData) {
      if (raw is Map<String, Object?>) {
        result.add(CatalogItemCategory.fromJson(raw));
      }
    }
    return result;
  }

  List<CatalogItem> _parseCatalogItems(List<Object?>? catData, Currency currency) {
    if (catData == null) {
      return const <CatalogItem>[];
    }
    final result = <CatalogItem>[];
    for (final raw in catData) {
      if (raw is Map<String, Object?>) {
        final normalized = <String, Object?>{
          ...raw,
          'categoryId': raw['categoryId'] ?? raw['category_id'],
          'categoryName': raw['categoryName'] ?? raw['category_name'],
          'thumbnailUrl': resolveBffImageUrl(
            _dio.options.baseUrl,
            (raw['thumbnailUrl'] ?? raw['thumbnail_url']) as String?,
          ),
        };
        result.add(CatalogItem.fromJson(normalized, currency));
      }
    }
    return result;
  }

  @override
  void startRealtimeSync({Duration pollInterval = const Duration(seconds: 30)}) {
    if (_disposed) {
      return;
    }
    _pollInterval = pollInterval;
    if (_realtimeRunning) {
      return;
    }
    _realtimeRunning = true;
    unawaited(_connectSseOrFallbackToPolling());
  }

  Future<void> _connectSseOrFallbackToPolling() async {
    if (!_realtimeRunning || _disposed) {
      return;
    }
    _cancelSseConnection();
    final cancelToken = CancelToken();
    _sseCancelToken = cancelToken;

    try {
      final response = await _dio.get<ResponseBody>(
        _sseEndpointPath,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: const <String, String>{
            'Accept': 'text/event-stream',
            'Cache-Control': 'no-cache',
          },
          receiveTimeout: Duration.zero,
        ),
      );
      final body = response.data;
      if (body == null || !_realtimeRunning || _disposed) {
        _startPollingFallback();
        return;
      }

      _stopPollTimer();
      _updateRealtimeStatus(
        _realtimeStatus.copyWith(
          transport: RealtimeSyncTransport.sse,
          pollIntervalSeconds: _pollInterval.inSeconds,
          clearLastError: true,
        ),
      );

      var currentEvent = '';
      _sseLineSubscription = utf8.decoder
          .bind(body.stream.map((chunk) => chunk.toList()))
          .transform(const LineSplitter())
          .listen(
            (line) {
              if (line.startsWith(':')) {
                return;
              }
              if (line.startsWith('event:')) {
                currentEvent = line.substring(6).trim().toLowerCase();
                return;
              }
              if (line.startsWith('data:')) {
                final payload = line.substring(5).trim();
                final isHeartbeat =
                    currentEvent == 'ping' ||
                    currentEvent == 'heartbeat' ||
                    payload.isEmpty ||
                    payload == 'ping';
                if (!isHeartbeat) {
                  unawaited(syncMasterData());
                }
                return;
              }
              if (line.isEmpty) {
                currentEvent = '';
              }
            },
            onError: (Object error) {
              if (_realtimeRunning && !_disposed) {
                _updateRealtimeStatus(_realtimeStatus.copyWith(lastError: error.toString()));
                _startPollingFallback();
              }
            },
            onDone: () {
              if (_realtimeRunning && !_disposed) {
                _startPollingFallback();
              }
            },
            cancelOnError: true,
          );
    } on DioException {
      if (_realtimeRunning && !_disposed) {
        _startPollingFallback();
      }
    }
  }

  void _startPollingFallback() {
    if (!_realtimeRunning || _disposed) {
      return;
    }
    _cancelSseConnection();
    _stopPollTimer();
    _updateRealtimeStatus(
      _realtimeStatus.copyWith(
        transport: RealtimeSyncTransport.polling,
        pollIntervalSeconds: _pollInterval.inSeconds,
      ),
    );
    _pollTimer = Timer.periodic(_pollInterval, (_) {
      if (_realtimeRunning && !_disposed) {
        unawaited(syncMasterData());
      }
    });
  }

  void _cancelSseConnection() {
    final token = _sseCancelToken;
    _sseCancelToken = null;
    if (token != null && !token.isCancelled) {
      token.cancel('Stopping SSE stream');
    }
    final sub = _sseLineSubscription;
    _sseLineSubscription = null;
    if (sub != null) {
      unawaited(sub.cancel());
    }
  }

  void _stopPollTimer() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  @override
  Future<void> stopRealtimeSync() async {
    _realtimeRunning = false;
    final token = _sseCancelToken;
    _sseCancelToken = null;
    if (token != null && !token.isCancelled) {
      token.cancel('Stopping SSE stream');
    }
    await _sseLineSubscription?.cancel();
    _sseLineSubscription = null;
    _stopPollTimer();
    _updateRealtimeStatus(
      _realtimeStatus.copyWith(transport: RealtimeSyncTransport.idle, isSyncing: false),
    );
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await stopRealtimeSync();
    await _progressController.close();
    await _statusController.close();
    await _dataChangedController.close();
  }
}
