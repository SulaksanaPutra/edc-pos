import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/features/boot_shift/application/bootstrap_failure.dart';
import 'package:pos/ports/master_data_sync_port.dart';

@immutable
final class AppBootstrapState extends Equatable {
  const AppBootstrapState({
    this.stage = SyncStage.openingDatabase,
    this.completedSteps = 0,
    this.totalSteps = 5,
    this.operatorCount = 0,
    this.catalogItemCount = 0,
    this.isReady = false,
    this.usedOfflineCache = false,
    this.failure,
  });

  final SyncStage stage;
  final int completedSteps;
  final int totalSteps;
  final int operatorCount;
  final int catalogItemCount;
  final bool isReady;
  final bool usedOfflineCache;
  final BootstrapFailure? failure;

  bool get isInProgress => !isReady && failure == null && stage != SyncStage.failed;

  bool get canContinueOffline => stage == SyncStage.offlineFallback || stage == SyncStage.failed;

  AppBootstrapState copyWith({
    SyncStage? stage,
    int? completedSteps,
    int? totalSteps,
    int? operatorCount,
    int? catalogItemCount,
    bool? isReady,
    bool? usedOfflineCache,
    BootstrapFailure? failure,
    bool clearFailure = false,
  }) {
    return AppBootstrapState(
      stage: stage ?? this.stage,
      completedSteps: completedSteps ?? this.completedSteps,
      totalSteps: totalSteps ?? this.totalSteps,
      operatorCount: operatorCount ?? this.operatorCount,
      catalogItemCount: catalogItemCount ?? this.catalogItemCount,
      isReady: isReady ?? this.isReady,
      usedOfflineCache: usedOfflineCache ?? this.usedOfflineCache,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    stage,
    completedSteps,
    totalSteps,
    operatorCount,
    catalogItemCount,
    isReady,
    usedOfflineCache,
    failure,
  ];
}
