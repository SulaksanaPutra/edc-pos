import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';
import 'package:pos/ports/master_data_sync_port.dart';

@immutable
final class AppBootstrapState extends Equatable {
  const AppBootstrapState({
    this.stage = SyncStage.openingDatabase,
    this.message = 'Initializing terminal database...',
    this.completedSteps = 0,
    this.totalSteps = 5,
    this.operatorCount = 0,
    this.catalogItemCount = 0,
    this.isReady = false,
    this.usedOfflineCache = false,
    this.errorMessage,
  });

  final SyncStage stage;
  final String message;
  final int completedSteps;
  final int totalSteps;
  final int operatorCount;
  final int catalogItemCount;
  final bool isReady;
  final bool usedOfflineCache;
  final String? errorMessage;

  bool get isInProgress => !isReady && errorMessage == null && stage != SyncStage.failed;

  bool get canContinueOffline => stage == SyncStage.offlineFallback || stage == SyncStage.failed;

  AppBootstrapState copyWith({
    SyncStage? stage,
    String? message,
    int? completedSteps,
    int? totalSteps,
    int? operatorCount,
    int? catalogItemCount,
    bool? isReady,
    bool? usedOfflineCache,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return AppBootstrapState(
      stage: stage ?? this.stage,
      message: message ?? this.message,
      completedSteps: completedSteps ?? this.completedSteps,
      totalSteps: totalSteps ?? this.totalSteps,
      operatorCount: operatorCount ?? this.operatorCount,
      catalogItemCount: catalogItemCount ?? this.catalogItemCount,
      isReady: isReady ?? this.isReady,
      usedOfflineCache: usedOfflineCache ?? this.usedOfflineCache,
      errorMessage: clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    stage,
    message,
    completedSteps,
    totalSteps,
    operatorCount,
    catalogItemCount,
    isReady,
    usedOfflineCache,
    errorMessage,
  ];
}
