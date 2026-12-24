import 'package:equatable/equatable.dart';

/// Events handled by `PreFlightIntegrityBloc`.
sealed class PreFlightIntegrityEvent extends Equatable {
  const PreFlightIntegrityEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Runs all 4 core pre-flight integrity checks.
final class PreFlightCheckRequested extends PreFlightIntegrityEvent {
  const PreFlightCheckRequested();
}

/// Synchronizes `DualClock` against trusted server epoch and re-evaluates.
final class PreFlightClockResyncRequested extends PreFlightIntegrityEvent {
  const PreFlightClockResyncRequested();
}
