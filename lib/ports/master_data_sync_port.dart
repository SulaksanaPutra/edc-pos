import 'package:aegistill_mpos/domain/entities/operator.dart';
import 'package:aegistill_mpos/domain/entities/terminal_config.dart';

/// Stage of initial terminal bootstrap and SQLite master data provisioning.
enum SyncStage {
  idle,
  openingDatabase,
  fetchingTerminalConfig,
  fetchingOperators,
  fetchingCatalog,
  provisioningSqlite,
  completed,
  offlineFallback,
  failed,
}

/// Active transport used by the background realtime synchronization engine.
enum RealtimeSyncTransport { idle, sse, polling, offline }

/// Immutable progress snapshot emitted while fetching API data and provisioning SQLite.
class SyncProgressSnapshot {
  const SyncProgressSnapshot({
    required this.stage,
    required this.message,
    required this.completedSteps,
    required this.totalSteps,
    this.operatorCount = 0,
    this.catalogItemCount = 0,
    this.errorMessage,
  });

  final SyncStage stage;
  final String message;
  final int completedSteps;
  final int totalSteps;
  final int operatorCount;
  final int catalogItemCount;
  final String? errorMessage;

  bool get isTerminal =>
      stage == SyncStage.completed ||
      stage == SyncStage.offlineFallback ||
      stage == SyncStage.failed;
}

/// Outcome of a master data sync or hard SQLite repopulation run.
class SyncResult {
  const SyncResult({
    required this.succeeded,
    required this.usedOfflineCache,
    required this.operatorCount,
    required this.catalogItemCount,
    required this.syncedAtMs,
    this.wasHardRepopulate = false,
    this.errorMessage,
  });

  final bool succeeded;
  final bool usedOfflineCache;
  final int operatorCount;
  final int catalogItemCount;
  final int syncedAtMs;
  final bool wasHardRepopulate;
  final String? errorMessage;
}

/// Snapshot of the background realtime sync transport (SSE or Auto-Polling).
class RealtimeSyncStatus {
  const RealtimeSyncStatus({
    required this.transport,
    required this.isSyncing,
    required this.syncCount,
    required this.pollIntervalSeconds,
    this.lastSyncedAtMs,
    this.lastError,
  });

  const RealtimeSyncStatus.initial({this.pollIntervalSeconds = 30})
    : transport = RealtimeSyncTransport.idle,
      isSyncing = false,
      syncCount = 0,
      lastSyncedAtMs = null,
      lastError = null;

  final RealtimeSyncTransport transport;
  final bool isSyncing;
  final int syncCount;
  final int pollIntervalSeconds;
  final int? lastSyncedAtMs;
  final String? lastError;

  RealtimeSyncStatus copyWith({
    RealtimeSyncTransport? transport,
    bool? isSyncing,
    int? syncCount,
    int? pollIntervalSeconds,
    int? lastSyncedAtMs,
    String? lastError,
    bool clearLastError = false,
  }) {
    return RealtimeSyncStatus(
      transport: transport ?? this.transport,
      isSyncing: isSyncing ?? this.isSyncing,
      syncCount: syncCount ?? this.syncCount,
      pollIntervalSeconds: pollIntervalSeconds ?? this.pollIntervalSeconds,
      lastSyncedAtMs: lastSyncedAtMs ?? this.lastSyncedAtMs,
      lastError: clearLastError ? null : (lastError ?? this.lastError),
    );
  }
}

/// Port for master data synchronization, SQLite provisioning, hard repopulation,
/// and realtime sync (SSE with automatic polling fallback).
abstract interface class MasterDataSyncPort {
  Stream<SyncProgressSnapshot> get progressStream;
  Stream<RealtimeSyncStatus> get realtimeStatusStream;
  Stream<SyncResult> get dataChangedStream;
  RealtimeSyncStatus get currentRealtimeStatus;
  bool get isRemoteConfigured;
  Operator get guestSelfCheckoutOperator;

  Future<SyncResult> provisionAndSyncMasterData();
  Future<SyncResult> syncMasterData();
  Future<SyncResult> hardRepopulateDatabase();
  Future<TerminalConfig> ensureGuestSelfCheckoutReady();
  void startRealtimeSync({Duration pollInterval = const Duration(seconds: 30)});
  Future<void> stopRealtimeSync();
  Future<void> dispose();
}
