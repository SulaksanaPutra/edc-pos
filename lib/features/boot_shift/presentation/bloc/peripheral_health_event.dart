import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/peripheral_health_state.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:equatable/equatable.dart';

/// Events handled by `PeripheralHealthBloc`.
sealed class PeripheralHealthEvent extends Equatable {
  const PeripheralHealthEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

/// Begins listening to peripheral streams and executes an initial probe.
final class PeripheralHealthStarted extends PeripheralHealthEvent {
  const PeripheralHealthStarted();
}

/// Executes an on-demand quick-check ping against EDC and receipt printer.
final class PeripheralQuickCheckRequested extends PeripheralHealthEvent {
  const PeripheralQuickCheckRequested();
}

/// Internal stream update carrying the latest EDC terminal readiness state.
final class PeripheralEdcHealthUpdated extends PeripheralHealthEvent {
  const PeripheralEdcHealthUpdated({required this.connectionState, required this.message});

  final EdcConnectionState connectionState;
  final String message;

  @override
  List<Object?> get props => <Object?>[connectionState, message];
}

/// Internal stream update carrying the latest receipt printer hardware status.
final class PeripheralPrinterHealthUpdated extends PeripheralHealthEvent {
  const PeripheralPrinterHealthUpdated({required this.status});

  final PrinterStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}
