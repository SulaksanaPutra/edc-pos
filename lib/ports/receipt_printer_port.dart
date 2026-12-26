enum PrinterStatus { paperOk, paperOut, lidOpen, lowBattery, bluetoothTimeout }

class PrinterDevice {
  const PrinterDevice({required this.deviceId, required this.name, required this.status});

  final String deviceId;
  final String name;
  final PrinterStatus status;
}

class ReceiptPrintRequest {
  const ReceiptPrintRequest({
    required this.orderId,
    required this.receiptNumber,
    required this.contentLines,
    required this.printCount,
  });

  final String orderId;
  final String receiptNumber;
  final List<String> contentLines;
  final int printCount;
}

abstract interface class ReceiptPrinterPort {
  Future<List<PrinterDevice>> discoverPrinters();
  Future<PrinterStatus> getStatus();
  Future<PrinterStatus> printReceipt(ReceiptPrintRequest request);
  Future<void> openCashDrawer();
}
