import 'package:equatable/equatable.dart';
import 'package:pos/ports/receipt_printer_port.dart';

sealed class ReceiptHostEvent extends Equatable {
  const ReceiptHostEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class ReceiptPrintSucceeded extends ReceiptHostEvent {
  const ReceiptPrintSucceeded();
}

final class ReceiptPrintFaulted extends ReceiptHostEvent {
  const ReceiptPrintFaulted(this.status);

  final PrinterStatus status;

  @override
  List<Object?> get props => <Object?>[status];
}
