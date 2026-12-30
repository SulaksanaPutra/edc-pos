import 'package:equatable/equatable.dart';

sealed class ChaosNetworkHardwareEvent extends Equatable {
  const ChaosNetworkHardwareEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ChaosNetworkFaultSet extends ChaosNetworkHardwareEvent {
  const ChaosNetworkFaultSet({
    required this.faultCode,
    required this.armed,
    required this.monotonicMs,
  });

  final String faultCode;
  final bool armed;
  final int monotonicMs;

  @override
  List<Object?> get props => <Object?>[faultCode, armed, monotonicMs];
}
