import 'package:equatable/equatable.dart';
import 'package:pos/features/chaos_console/application/chaos_telemetry_event.dart';

final class ChaosNetworkHardwareState extends Equatable {
  const ChaosNetworkHardwareState({
    this.armedFaults = const <String>{},
    this.events = const <ChaosTelemetryEvent>[],
  });

  final Set<String> armedFaults;
  final List<ChaosTelemetryEvent> events;

  bool isArmed(String faultCode) => armedFaults.contains(faultCode);

  @override
  List<Object?> get props => <Object?>[armedFaults, events];
}
