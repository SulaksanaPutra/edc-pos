import 'package:equatable/equatable.dart';

sealed class StagingChaosCockpitEvent extends Equatable {
  const StagingChaosCockpitEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class StagingChaosFaultToggled extends StagingChaosCockpitEvent {
  const StagingChaosFaultToggled({required this.faultName, required this.armed});

  final String faultName;
  final bool armed;

  @override
  List<Object?> get props => <Object?>[faultName, armed];
}

final class StagingChaosAllFaultsCleared extends StagingChaosCockpitEvent {
  const StagingChaosAllFaultsCleared();
}

final class StagingChaosSandboxResetStarted extends StagingChaosCockpitEvent {
  const StagingChaosSandboxResetStarted();
}

final class StagingChaosLogAppended extends StagingChaosCockpitEvent {
  const StagingChaosLogAppended(this.line);

  final String line;

  @override
  List<Object?> get props => <Object?>[line];
}
