enum PrinterStatus { paperOk, paperOut, lidOpen, lowBattery, bluetoothTimeout }

class PrinterDevice {
  const PrinterDevice({
    required this.deviceId,
    required this.name,
    required this.status,
    this.isActive = false,
  });

  final String deviceId;
  final String name;
  final PrinterStatus status;
  final bool isActive;
}

class ReceiptPrintRequest {
  const ReceiptPrintRequest({
    required this.orderId,
    required this.receiptNumber,
    required this.contentLines,
    required this.printCount,
    this.duplicateLabel,
  });

  final String orderId;
  final String receiptNumber;
  final List<String> contentLines;
  final int printCount;
  final String? duplicateLabel;
}

abstract interface class ReceiptPrinterPort {
  Future<List<PrinterDevice>> discoverPrinters();
  Future<PrinterDevice?> getActivePrinter();
  Future<void> setActivePrinter(String deviceId);
  Future<PrinterStatus> getStatus();
  Future<PrinterStatus> printReceipt(ReceiptPrintRequest request);
  Future<void> openCashDrawer();
}
