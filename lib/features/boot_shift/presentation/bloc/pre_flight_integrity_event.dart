import 'package:equatable/equatable.dart';

sealed class PreFlightIntegrityEvent extends Equatable {
  const PreFlightIntegrityEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class PreFlightCheckRequested extends PreFlightIntegrityEvent {
  const PreFlightCheckRequested();
}

final class PreFlightClockResyncRequested extends PreFlightIntegrityEvent {
  const PreFlightClockResyncRequested();
}
