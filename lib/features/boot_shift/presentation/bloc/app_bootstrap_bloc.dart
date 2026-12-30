import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_event.dart';
import 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_state.dart';
import 'package:pos/ports/master_data_sync_port.dart';

export 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_event.dart';
export 'package:pos/features/boot_shift/presentation/bloc/app_bootstrap_state.dart';

class AppBootstrapBloc extends Bloc<AppBootstrapEvent, AppBootstrapState> {
  AppBootstrapBloc({
    required MasterDataSyncPort masterDataSync,
    Duration pollInterval = const Duration(seconds: 30),
  }) : _masterDataSync = masterDataSync,
       _pollInterval = pollInterval,
       super(const AppBootstrapState()) {
    on<AppBootstrapStarted>(_onStarted);
    on<AppBootstrapProgressUpdated>(_onProgressUpdated);
    on<AppBootstrapOfflineContinued>(_onOfflineContinued);
    _progressSubscription = _masterDataSync.progressStream.listen((snapshot) {
      if (!isClosed) {
        add(AppBootstrapProgressUpdated(snapshot));
      }
    });
  }

  final MasterDataSyncPort _masterDataSync;
  final Duration _pollInterval;
  StreamSubscription<SyncProgressSnapshot>? _progressSubscription;

  void _onProgressUpdated(AppBootstrapProgressUpdated event, Emitter<AppBootstrapState> emit) {
    final snapshot = event.snapshot;
    emit(
      state.copyWith(
        stage: snapshot.stage,
        message: snapshot.message,
        completedSteps: snapshot.completedSteps,
        totalSteps: snapshot.totalSteps,
        operatorCount: snapshot.operatorCount,
        catalogItemCount: snapshot.catalogItemCount,
        errorMessage: snapshot.errorMessage == null
            ? null
            : _friendlyErrorMessage(snapshot.errorMessage),
        clearErrorMessage: snapshot.errorMessage == null,
      ),
    );
  }

  Future<void> _onStarted(AppBootstrapStarted event, Emitter<AppBootstrapState> emit) async {
    emit(
      const AppBootstrapState(message: 'Opening encrypted SQLite database...', completedSteps: 1),
    );
    try {
      final result = await _masterDataSync.provisionAndSyncMasterData();
      if (isClosed) {
        return;
      }
      if (result.succeeded) {
        _masterDataSync.startRealtimeSync(pollInterval: _pollInterval);
        emit(
          state.copyWith(
            stage: result.usedOfflineCache ? SyncStage.offlineFallback : SyncStage.completed,
            message: result.usedOfflineCache
                ? 'Local SQLite ready (${result.catalogItemCount} items cached).'
                : 'Synced ${result.catalogItemCount} items and ${result.operatorCount} operators.',
            completedSteps: state.totalSteps,
            operatorCount: result.operatorCount,
            catalogItemCount: result.catalogItemCount,
            isReady: true,
            usedOfflineCache: result.usedOfflineCache,
            clearErrorMessage: true,
          ),
        );
      } else {
        emit(
          state.copyWith(
            stage: SyncStage.offlineFallback,
            message: "Couldn't connect to the server.",
            operatorCount: result.operatorCount,
            catalogItemCount: result.catalogItemCount,
            isReady: false,
            usedOfflineCache: true,
            errorMessage: _friendlyErrorMessage(result.errorMessage),
          ),
        );
      }
    } on Object catch (error) {
      if (isClosed) {
        return;
      }
      emit(
        state.copyWith(
          stage: SyncStage.failed,
          message: "Couldn't connect to the server.",
          isReady: false,
          errorMessage: _friendlyErrorMessage(error.toString()),
        ),
      );
    }
  }

  void _onOfflineContinued(AppBootstrapOfflineContinued event, Emitter<AppBootstrapState> emit) {
    _masterDataSync.startRealtimeSync(pollInterval: _pollInterval);
    emit(state.copyWith(isReady: true, usedOfflineCache: true));
  }

  static String _friendlyErrorMessage(String? rawError) {
    final normalized = (rawError ?? '').toLowerCase();
    if (normalized.contains('timeout') ||
        normalized.contains('timed out') ||
        normalized.contains('504')) {
      return 'Connection timed out. Check your internet connection and try again, or continue working offline.';
    }
    return 'Check your internet connection and try again, or continue working offline.';
  }

  @override
  Future<void> close() async {
    await _progressSubscription?.cancel();
    await super.close();
  }
}
