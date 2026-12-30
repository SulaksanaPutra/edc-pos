import 'package:equatable/equatable.dart';

sealed class PinLockoutEvent extends Equatable {
  const PinLockoutEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class PinLockoutFailedAttemptRecorded extends PinLockoutEvent {
  const PinLockoutFailedAttemptRecorded();
}

final class PinLockoutSuccessRecorded extends PinLockoutEvent {
  const PinLockoutSuccessRecorded();
}

final class PinLockoutCountdownRefreshed extends PinLockoutEvent {
  const PinLockoutCountdownRefreshed();
}

final class PinLockoutSupervisorOverrideQrSubmitted extends PinLockoutEvent {
  const PinLockoutSupervisorOverrideQrSubmitted(this.rawPayload);

  final String rawPayload;

  @override
  List<Object?> get props => <Object?>[rawPayload];
}
