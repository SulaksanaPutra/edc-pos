import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/features/boot_shift/application/bootstrap_failure.dart';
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
        completedSteps: snapshot.completedSteps,
        totalSteps: snapshot.totalSteps,
        operatorCount: snapshot.operatorCount,
        catalogItemCount: snapshot.catalogItemCount,
        failure: snapshot.errorMessage == null ? null : _failureFor(snapshot.errorMessage),
        clearFailure: snapshot.errorMessage == null,
      ),
    );
  }

  Future<void> _onStarted(AppBootstrapStarted event, Emitter<AppBootstrapState> emit) async {
    emit(const AppBootstrapState(completedSteps: 1));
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
            completedSteps: state.totalSteps,
            operatorCount: result.operatorCount,
            catalogItemCount: result.catalogItemCount,
            isReady: true,
            usedOfflineCache: result.usedOfflineCache,
            clearFailure: true,
          ),
        );
      } else {
        emit(
          state.copyWith(
            stage: SyncStage.offlineFallback,
            operatorCount: result.operatorCount,
            catalogItemCount: result.catalogItemCount,
            isReady: false,
            usedOfflineCache: true,
            failure: _failureFor(result.errorMessage),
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
          isReady: false,
          failure: _failureFor(error.toString()),
        ),
      );
    }
  }

  void _onOfflineContinued(AppBootstrapOfflineContinued event, Emitter<AppBootstrapState> emit) {
    _masterDataSync.startRealtimeSync(pollInterval: _pollInterval);
    emit(state.copyWith(isReady: true, usedOfflineCache: true));
  }

  static BootstrapFailure _failureFor(String? rawError) {
    final normalized = (rawError ?? '').toLowerCase();
    if (normalized.contains('timeout') ||
        normalized.contains('timed out') ||
        normalized.contains('504')) {
      return BootstrapFailure.timedOut;
    }
    return BootstrapFailure.unavailable;
  }

  @override
  Future<void> close() async {
    await _progressSubscription?.cancel();
    await super.close();
  }
}
