import 'package:pos/core/copy/strings/receipt_strings.dart';
import 'package:pos/ports/receipt_printer_port.dart';

extension PrinterStatusLabels on ReceiptStrings {
  String printerStatus(PrinterStatus status) => switch (status) {
    PrinterStatus.paperOk => paperOk,
    PrinterStatus.paperOut => paperOut,
    PrinterStatus.lidOpen => lidOpen,
    PrinterStatus.lowBattery => lowBattery,
    PrinterStatus.bluetoothTimeout => bluetoothTimeout,
  };
}
