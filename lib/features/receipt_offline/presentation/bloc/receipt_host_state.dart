import 'package:equatable/equatable.dart';
import 'package:pos/ports/receipt_printer_port.dart';

final class ReceiptHostState extends Equatable {
  const ReceiptHostState({this.printCount = 0, this.lastFaultStatus});

  final int printCount;
  final PrinterStatus? lastFaultStatus;

  @override
  List<Object?> get props => <Object?>[printCount, lastFaultStatus];
}
