import 'package:aegistill_mpos/features/boot_shift/presentation/bloc/peripheral_health_state.dart';
import 'package:aegistill_mpos/ports/receipt_printer_port.dart';
import 'package:equatable/equatable.dart';

sealed class PeripheralHealthEvent extends Equatable {
  const PeripheralHealthEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class PeripheralHealthStarted extends PeripheralHealthEvent {
  const PeripheralHealthStarted();
}

final class PeripheralQuickCheckRequested extends PeripheralHealthEvent {
  const PeripheralQuickCheckRequested();
}

final class PeripheralEdcHealthUpdated extends PeripheralHealthEvent {
  const PeripheralEdcHealthUpdated({required this.connectionState, required this.message});

  final EdcConnectionState connectionState;
  final String message;

  @override
  List<Object?> get props => <Object?>[connectionState, message];
}

final class PeripheralPrinterHealthUpdated extends PeripheralHealthEvent {
  const PeripheralPrinterHealthUpdated({required this.status});

  final PrinterStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}
