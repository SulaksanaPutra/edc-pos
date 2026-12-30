import 'package:equatable/equatable.dart';

final class StagingChaosCockpitState extends Equatable {
  const StagingChaosCockpitState({
    this.armedFaults = const <String>{},
    this.logLines = const <String>['[STAGING] Chaos Cockpit ready.'],
  });

  final Set<String> armedFaults;
  final List<String> logLines;

  @override
  List<Object?> get props => <Object?>[armedFaults, logLines];
}
