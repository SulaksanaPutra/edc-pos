import 'package:equatable/equatable.dart';
import 'package:pos/domain/enums/structured_reason_code.dart';

sealed class SupervisorElevationEvent extends Equatable {
  const SupervisorElevationEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class SupervisorElevationReasonCodeSelected extends SupervisorElevationEvent {
  const SupervisorElevationReasonCodeSelected(this.code);

  final StructuredReasonCode code;

  @override
  List<Object?> get props => <Object?>[code];
}

final class SupervisorElevationRefundAmountChanged extends SupervisorElevationEvent {
  const SupervisorElevationRefundAmountChanged(this.amountMinor);

  final int amountMinor;

  @override
  List<Object?> get props => <Object?>[amountMinor];
}

final class SupervisorElevationVelocityReauthChanged extends SupervisorElevationEvent {
  const SupervisorElevationVelocityReauthChanged({required this.confirmed});

  final bool confirmed;

  @override
  List<Object?> get props => <Object?>[confirmed];
}

final class SupervisorElevationPinDigitPressed extends SupervisorElevationEvent {
  const SupervisorElevationPinDigitPressed(this.digit);

  final String digit;

  @override
  List<Object?> get props => <Object?>[digit];
}

final class SupervisorElevationPinBackspacePressed extends SupervisorElevationEvent {
  const SupervisorElevationPinBackspacePressed();
}

final class SupervisorElevationPinCleared extends SupervisorElevationEvent {
  const SupervisorElevationPinCleared();
}

final class SupervisorElevationSubmitted extends SupervisorElevationEvent {
  const SupervisorElevationSubmitted();
}
