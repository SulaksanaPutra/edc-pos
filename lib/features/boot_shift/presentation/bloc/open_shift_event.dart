import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/operator.dart';

sealed class OpenShiftEvent extends Equatable {
  const OpenShiftEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class OpenShiftInitialized extends OpenShiftEvent {
  const OpenShiftInitialized();
}

final class OpenShiftClockResyncRequested extends OpenShiftEvent {
  const OpenShiftClockResyncRequested();
}

final class OpenShiftOperatorSelected extends OpenShiftEvent {
  const OpenShiftOperatorSelected(this.operator);

  final Operator operator;

  @override
  List<Object?> get props => <Object?>[operator];
}

final class OpenShiftBadgePayloadScanned extends OpenShiftEvent {
  const OpenShiftBadgePayloadScanned(this.rawPayload);

  final String rawPayload;

  @override
  List<Object?> get props => <Object?>[rawPayload];
}

final class OpenShiftDefaultFloatSelected extends OpenShiftEvent {
  const OpenShiftDefaultFloatSelected();
}

final class OpenShiftPriorDropFloatSelected extends OpenShiftEvent {
  const OpenShiftPriorDropFloatSelected();
}

final class OpenShiftOpeningFloatChanged extends OpenShiftEvent {
  const OpenShiftOpeningFloatChanged(this.amountMinor);

  final int amountMinor;

  @override
  List<Object?> get props => <Object?>[amountMinor];
}

final class OpenShiftPinDigitPressed extends OpenShiftEvent {
  const OpenShiftPinDigitPressed(this.digit);

  final String digit;

  @override
  List<Object?> get props => <Object?>[digit];
}

final class OpenShiftPinBackspacePressed extends OpenShiftEvent {
  const OpenShiftPinBackspacePressed();
}

final class OpenShiftPinCleared extends OpenShiftEvent {
  const OpenShiftPinCleared();
}

final class OpenShiftRandomizeDigitsToggled extends OpenShiftEvent {
  const OpenShiftRandomizeDigitsToggled();
}

final class OpenShiftSubmitted extends OpenShiftEvent {
  const OpenShiftSubmitted();
}
