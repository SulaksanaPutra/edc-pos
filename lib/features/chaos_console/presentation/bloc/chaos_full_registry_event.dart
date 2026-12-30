import 'package:equatable/equatable.dart';

sealed class ChaosFullRegistryEvent extends Equatable {
  const ChaosFullRegistryEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ChaosRegistryFaultToggled extends ChaosFullRegistryEvent {
  const ChaosRegistryFaultToggled({required this.faultCode, required this.armed});

  final String faultCode;
  final bool armed;

  @override
  List<Object?> get props => <Object?>[faultCode, armed];
}

final class ChaosRegistryLedgerHeadAdvanced extends ChaosFullRegistryEvent {
  const ChaosRegistryLedgerHeadAdvanced(this.sequence);

  final int sequence;

  @override
  List<Object?> get props => <Object?>[sequence];
}

final class ChaosRegistryAllFaultsCleared extends ChaosFullRegistryEvent {
  const ChaosRegistryAllFaultsCleared();
}

final class ChaosRegistrySandboxReset extends ChaosFullRegistryEvent {
  const ChaosRegistrySandboxReset();
}
